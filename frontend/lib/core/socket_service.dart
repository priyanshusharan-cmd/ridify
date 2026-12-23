import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'constants.dart';

/// Singleton Socket.IO service — ONE connection shared across all screens.
/// Manages user registration, room joining/leaving, and auto-reconnect.
class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  io.Socket? _socket;
  String? _userEmail;
  String? _accessToken;
  final Map<String, int> _joinedRidesCount = {};
  final Map<String, List<void Function(dynamic)>> _eventListeners = {};
  Timer? _healthCheckTimer;
  final List<Function> _reconnectCallbacks = [];
  bool _searchRoomJoined = false;
  bool _hasConnectedBefore = false;

  /// Called when the server refuses our token, so it can be renewed.
  Future<void> Function()? onTokenRejected;

  /// The single shared socket. Created lazily on first access.
  io.Socket get socket {
    _socket ??= _createSocket();
    return _socket!;
  }

  bool get isConnected => _socket?.connected ?? false;

  io.Socket _createSocket() {
    final accessToken = _accessToken ?? '';
    final s = io.io(kBaseUrl, <String, dynamic>{
      // Web often struggles with websockets on some deployments, keep polling fallback.
      // Mobile works best directly with websockets for robust connections.
      'transports': kIsWeb ? ['polling', 'websocket'] : ['websocket'],
      'autoConnect': false, // Don't auto-connect until token is set
      'forceNew': true,
      'auth': {'token': accessToken},
      'reconnection': true,
      'reconnectionDelay': 1000,
      'reconnectionDelayMax': 5000,
      'reconnectionAttempts': 9999, // Keep trying to reconnect on mobile data
      'timeout': 20000,
    });

    s.onConnect((_) {
      debugPrint('🔌 Socket connected: ${s.id}');
      // Rooms don't survive a reconnect
      for (final rideId in _joinedRidesCount.keys) {
        s.emit('join_ride', {'rideId': rideId});
      }
      if (_searchRoomJoined) s.emit('join_global_search_room');
      // Events sent while we were away are lost, so screens reload. This also
      // covers a socket we replaced ourselves (app resumed, new token).
      if (_hasConnectedBefore) refreshListeners();
      _hasConnectedBefore = true;
    });

    s.onDisconnect((_) => debugPrint('🔌 Socket disconnected'));
    s.onConnectError((e) {
      final details = e is Map ? e['data'] : null;
      final code = details is Map ? details['code'] : null;
      if (code != null && code != 'UNAVAILABLE') onTokenRejected?.call();
    });
    s.onError((e) => debugPrint('❌ Socket Error: $e'));

    // Re-attach all registered listeners
    for (final entry in _eventListeners.entries) {
      for (final handler in entry.value) {
        s.on(entry.key, handler);
      }
    }

    return s;
  }

  void registerUser(String userEmail, String accessToken) {
    final needsRecreate = _userEmail != userEmail || _accessToken != accessToken;
    _userEmail = userEmail;
    _accessToken = accessToken;

    if (_socket != null && needsRecreate) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }

    if (!socket.connected) socket.connect();
    _startHealthCheck();
  }

  void _startHealthCheck() {
    _healthCheckTimer?.cancel();
    // Check socket health every 10 seconds
    _healthCheckTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_socket != null && !_socket!.connected && _userEmail != null) {
        debugPrint('🔌 Health check: Socket disconnected, attempting reconnection...');
        _socket!.connect();
      }
    });
  }

  void on(String event, void Function(dynamic) handler) {
    _eventListeners.putIfAbsent(event, () => []).add(handler);
    if (_socket != null) {
      _socket!.on(event, handler);
    }
  }

  void off(String event, void Function(dynamic) handler) {
    final list = _eventListeners[event];
    if (list != null) {
      list.remove(handler);
      if (_socket != null) {
        // Since socket.off() in Dart socket_io_client removes ALL listeners for the event,
        // we must clear it entirely and re-attach only the remaining ones.
        _socket!.off(event);
        for (final h in list) {
          _socket!.on(event, h);
        }
      }
    }
  }

  /// Ask every open screen to reload its data from the server.
  void refreshListeners() {
    for (final callback in List.of(_reconnectCallbacks)) {
      callback();
    }
  }

  void addReconnectCallback(Function callback) {
    if (!_reconnectCallbacks.contains(callback)) {
      _reconnectCallbacks.add(callback);
    }
  }

  void removeReconnectCallback(Function callback) {
    _reconnectCallbacks.remove(callback);
  }

  /// Join a ride room for targeted events.
  void joinRide(String rideId) {
    if (rideId.isEmpty) return;
    int count = _joinedRidesCount[rideId] ?? 0;
    _joinedRidesCount[rideId] = count + 1;
    if (count == 0) {
      socket.emit('join_ride', {'rideId': rideId});
    }
  }

  /// Leave a ride room.
  void leaveRide(String rideId) {
    if (rideId.isEmpty) return;
    int count = _joinedRidesCount[rideId] ?? 0;
    if (count > 0) {
      count--;
      if (count == 0) {
        _joinedRidesCount.remove(rideId);
        _socket?.emit('leave_ride', {'rideId': rideId});
      } else {
        _joinedRidesCount[rideId] = count;
      }
    }
  }

  /// Join the global search room to receive broadcasted ride updates.
  void joinGlobalSearch() {
    _searchRoomJoined = true;
    socket.emit('join_global_search_room');
  }

  /// Leave the global search room.
  void leaveGlobalSearch() {
    _searchRoomJoined = false;
    _socket?.emit('leave_global_search_room');
  }

  /// Full cleanup (e.g., on logout).
  void dispose() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
    for (final rideId in List.from(_joinedRidesCount.keys)) {
      _socket?.emit('leave_ride', {'rideId': rideId});
    }
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _joinedRidesCount.clear();
    _eventListeners.clear();
    _reconnectCallbacks.clear();
    _searchRoomJoined = false;
    _hasConnectedBefore = false;
    onTokenRejected = null;
    _userEmail = null;
    _accessToken = null;
  }

  void updateAccessToken(String newAccessToken) {
    if (_accessToken == newAccessToken) return;
    _accessToken = newAccessToken;
    if (_socket != null) _replaceSocket();
  }

  /// Force reconnect socket (e.g., when app resumes from background on mobile data)
  void forceReconnect() {
    if (_socket != null && !_socket!.connected) {
      debugPrint('🔌 Forcing socket reconnection...');
      _replaceSocket();
    }
  }

  void _replaceSocket() {
    _socket!.disconnect();
    _socket!.dispose();
    _socket = null;
    Future.delayed(const Duration(milliseconds: 200), () {
      // The user may have signed out in the meantime.
      if (_userEmail != null && _accessToken != null && !socket.connected) socket.connect();
    });
  }

  /// Recursively converts all nested [Map<dynamic, dynamic>] (from socket.io JSON
  /// parsing) into [Map<String, dynamic>] so Dart code can access keys safely.
  static Map<String, dynamic> deepConvertMap(dynamic data) {
    if (data is Map) {
      return data.map<String, dynamic>(
        (key, value) => MapEntry(key.toString(), _deepConvertValue(value)),
      );
    }
    return <String, dynamic>{};
  }

  static dynamic _deepConvertValue(dynamic value) {
    if (value is Map) {
      return value.map<String, dynamic>(
        (k, v) => MapEntry(k.toString(), _deepConvertValue(v)),
      );
    } else if (value is List) {
      return value.map((e) => _deepConvertValue(e)).toList();
    }
    return value;
  }
}
