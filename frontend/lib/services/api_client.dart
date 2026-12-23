import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import 'token_service.dart';
import '../core/socket_service.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../screens/login_screen.dart';

enum _Refresh {
  /// We have a new access token.
  renewed,

  /// The server says this session is over.
  ended,

  /// No answer (offline, server waking up). The session may still be fine.
  unavailable,
}

class ApiClient {
  // A 401 from these means "wrong password or code", not "your session ended".
  static const _signedOutPaths = [
    '/api/auth/login',
    '/api/auth/register',
    '/api/auth/signup-otp-request',
    '/api/auth/login-otp-request',
    '/api/auth/change-password',
  ];

  static Future<http.Response> get(String path) => _request('GET', path);

  static Future<http.Response> post(String path, Map<String, dynamic> body, {Duration timeout = kHttpTimeout}) =>
      _request('POST', path, body: body, timeout: timeout);

  static Future<http.Response> patch(String path, [Map<String, dynamic>? body]) => _request('PATCH', path, body: body);

  static Future<http.Response> delete(String path) => _request('DELETE', path);

  /// The `error` text of a failed response, or [fallback] when there is none
  /// (for example an HTML error page from the host while the server restarts).
  static String errorOf(http.Response response, String fallback) {
    try {
      final error = jsonDecode(response.body)['error'];
      if (error is String && error.isNotEmpty) return error;
    } catch (_) {}
    return fallback;
  }

  static Future<http.Response> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = kHttpTimeout,
  }) async {
    final response = await _send(method, path, body, timeout);
    if (_signedOutPaths.contains(path)) return response;

    if (_accountIsGone(response)) {
      await _signOut();
      return response;
    }
    if (response.statusCode != 401) return response;

    switch (await _refreshOnce()) {
      case _Refresh.renewed:
        debugPrint('Token refreshed, retrying: $method');
        return _send(method, path, body, timeout);
      case _Refresh.ended:
        await _signOut();
      case _Refresh.unavailable:
        break; // Keep the session; the caller shows an error and can retry.
    }
    return response;
  }

  static Future<http.Response> _send(String method, String path, Map<String, dynamic>? body, Duration timeout) async {
    final token = await TokenService.getAccessToken();
    final request = http.Request(method, Uri.parse('$kBaseUrl$path'))
      ..headers.addAll({
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
    if (body != null) request.body = jsonEncode(body);
    final client = http.Client();
    try {
      return await client.send(request).then(http.Response.fromStream).timeout(timeout);
    } finally {
      client.close();
    }
  }

  static bool _accountIsGone(http.Response response) {
    try {
      final code = jsonDecode(response.body)['code'];
      return code == 'USER_DELETED' || code == 'ACCOUNT_BANNED';
    } catch (_) {
      return false; // not JSON, or a list
    }
  }

  // Several requests can hit an expired token together; they share one refresh.
  static Future<_Refresh>? _refreshing;

  static Future<_Refresh> _refreshOnce() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  static Future<_Refresh> _refresh() async {
    final refreshToken = await TokenService.getRefreshToken();
    if (refreshToken == null) return _Refresh.ended;
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/api/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      ).timeout(kHttpTimeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await TokenService.saveTokens(
          accessToken: data['accessToken'],
          // The server sends a new refresh token when the old one gets old.
          refreshToken: data['refreshToken'] ?? refreshToken,
        );
        SocketService().updateAccessToken(data['accessToken']);
        return _Refresh.renewed;
      }
      if ([400, 401, 403, 404].contains(response.statusCode)) return _Refresh.ended;
    } catch (_) {}
    return _Refresh.unavailable;
  }

  /// The realtime connection was refused because of its token. Get a new one,
  /// or sign out if the session is over.
  static Future<void> renewAfterSocketRejection() async {
    if (await TokenService.getAccessToken() == null) return;
    if (await _refreshOnce() == _Refresh.ended) await _signOut();
  }

  static Future<void> _signOut() async {
    // Other requests may fail for the same reason; one login screen is enough.
    if (await TokenService.getAccessToken() == null && await TokenService.getRefreshToken() == null) return;
    await TokenService.clearTokens();
    SocketService().dispose();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
