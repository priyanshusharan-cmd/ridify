import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../services/chat_service.dart';
import '../services/location_service.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/map.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/swipe_reply.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';

/// Everyone on one ride, talking.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.myName,
    required this.myEmail,
    required this.otherName,
    required this.rideId,
  });
  final String myName, myEmail, otherName, rideId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final String _me = widget.myEmail.toLowerCase().trim();
  final _text = TextEditingController(), _scroll = ScrollController(), _focus = FocusNode();
  final List<Map<String, dynamic>> _messages = [];
  final _heard = <MapEntry<String, void Function(dynamic)>>[];
  Map<String, dynamic>? _replyTo;
  RideView? _ride;
  bool _loaded = false, _locating = false;

  /// Numbers messages that were shown before the server confirmed them.
  int _own = 0;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    SocketService().joinRide(widget.rideId);
    SocketService().addReconnectCallback(_load);
    void hear(dynamic data) => _received(SocketService.deepConvertMap(data));
    SocketService().on('receive_message', hear);
    _heard.add(MapEntry('receive_message', hear));
    _load();
    _poll = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    SocketService().removeReconnectCallback(_load);
    for (final h in _heard) {
      SocketService().off(h.key, h.value);
    }
    SocketService().leaveRide(widget.rideId);
    _text.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// False while someone has scrolled up to read older messages.
  bool get _atEnd => !_scroll.hasClients || _scroll.offset < 80;

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.animateTo(0, duration: Motion.base, curve: Motion.out);
  });

  Future<void> _load() async {
    try {
      final data = await RideService.getRideById(widget.rideId);
      if (!mounted) return;
      final all = data['chatMessages'] as List? ?? const [];
      final fresh = [
        for (final m in all.skip(all.length > 50 ? all.length - 50 : 0))
          {
            'sender': m['sender'],
            'senderEmail': m['senderEmail'] ?? '',
            'text': m['text'],
            'timestamp': m['timestamp'],
            'replyTo': m['replyTo'],
          },
      ];
      // Mine that the server doesn't know yet stay
      final waiting = [
        for (final m in _messages)
          if (m['_own'] != null && !fresh.any((f) => _same(f, m))) m,
      ];
      setState(() {
        _ride = RideView(data);
        _loaded = true;
        _messages
          ..clear()
          ..addAll(fresh)
          ..addAll(waiting);
      });
    } catch (e) {
      debugPrint('Chat did not load: $e');
    }
  }

  static bool _same(Map a, Map b) =>
      a['timestamp'] == b['timestamp'] && a['senderEmail'] == b['senderEmail'] && a['text'] == b['text'];

  /// The same message can arrive twice, and my own comes back as an echo.
  void _received(Map<String, dynamic> m) {
    if (!mounted || m['rideId'] != widget.rideId) return;
    var i = _messages.indexWhere((x) => _same(x, m));
    if (i < 0) {
      i = _messages.indexWhere(
        (x) =>
            x['_own'] != null &&
            x['_sending'] == true &&
            x['senderEmail'] == m['senderEmail'] &&
            x['text'] == m['text'],
      );
    }
    final stay = _atEnd;
    setState(
      () => i < 0
          ? _messages.add(m)
          : _messages[i] = {...m, if (_messages[i]['_own'] != null) '_own': _messages[i]['_own']},
    );
    if (i < 0 && stay) _toEnd();
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    _deliver(text);
  }

  void _again(Map<String, dynamic> m) {
    setState(() {
      _messages.remove(m);
      _replyTo = m['replyTo'] is Map ? SocketService.deepConvertMap(m['replyTo']) : null;
    });
    _deliver(m['text'] as String);
  }

  /// Shows the message at once and settles it with the server after.
  Future<void> _deliver(String text) async {
    final reply = _replyTo, own = ++_own;
    HapticFeedback.lightImpact();
    setState(() {
      _replyTo = null;
      _messages.add({
        'sender': widget.myName,
        'senderEmail': _me,
        'text': text,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'replyTo': reply,
        '_own': own,
        '_sending': true,
      });
    });
    _toEnd();
    void settle(Map<String, dynamic> Function(Map<String, dynamic>) change) {
      final i = _messages.indexWhere((m) => m['_own'] == own);
      if (mounted && i >= 0) setState(() => _messages[i] = change(_messages[i]));
    }

    try {
      final sent = await ChatService.sendMessage(
        widget.rideId,
        widget.myName,
        widget.myEmail,
        text,
        '',
        replyTo: reply,
      );
      settle((m) => {...(sent.isEmpty ? m : sent), '_own': own, '_sending': false});
    } catch (e) {
      debugPrint('Send: $e');
      settle((m) => {...m, '_sending': false, '_failed': true});
    }
  }

  Future<void> _sendPlace() async {
    if (_locating) return;
    setState(() => _locating = true);
    final p = await LocationService.getCurrentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) return Toast.bad(context, 'Turn on location for Ridify in Settings to send it.');
    _deliver('LOCATION:${p.latitude},${p.longitude}');
  }

  void _reply(Map<String, dynamic> m) {
    setState(() => _replyTo = {'sender': m['sender'], 'text': m['text']});
    _focus.requestFocus();
  }

  static LatLng? _place(Object? text) {
    final s = '$text';
    if (!s.startsWith('LOCATION:')) return null;
    final c = s.substring(9).split(',');
    final lat = double.tryParse(c.first), lng = c.length == 2 ? double.tryParse(c[1]) : null;
    return lat == null || lng == null ? null : LatLng(lat, lng);
  }

  static String _short(Object? text) => _place(text) == null ? '$text' : 'Shared location';

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = _ride, leaves = r?.leaves;
    final others = r == null
        ? <String>[]
        : [
            if (!r.isDriver(_me)) r.driverName,
            for (final p in r.riders)
              if (p.email != _me && !p.dropped) p.name,
          ];
    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(6, MediaQuery.paddingOf(context).top + 6, 16, 10),
            decoration: BoxDecoration(
              color: c.bg,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                Pressable(
                  onTap: () => Navigator.maybePop(context),
                  label: 'Back',
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(child: RIcon(Ic.back, size: 22, color: c.ink)),
                  ),
                ),
                if (others.isNotEmpty) ...[
                  SizedBox(
                    width: 42 + 24.0 * (others.length > 3 ? 2 : others.length - 1),
                    height: 42,
                    child: Stack(
                      children: [
                        for (final (i, n) in others.take(3).indexed)
                          Positioned(
                            left: 24.0 * i,
                            child: Avatar(n, size: 42, ring: c.bg),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 11),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        others.isEmpty ? (_loaded ? 'Just you so far' : widget.otherName) : others.join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.of(17, 700, color: c.ink, height: 1.25),
                      ),
                      if (r != null)
                        Text(
                          'Ride to ${placeName(r.toFor(_me))}${leaves == null ? '' : ', ${clockLabel(leaves)}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T.small.copyWith(color: c.sub),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: !_loaded && _messages.isEmpty
                ? const Center(child: Dots())
                : _messages.isEmpty
                ? const Center(
                    child: SingleChildScrollView(
                      child: Blank(
                        icon: Ic.chat,
                        title: 'Say hello',
                        text: 'Agree on where to meet. Everyone on this ride can read it.',
                      ),
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    controller: _scroll,
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) => _bubble(_messages.length - 1 - i),
                  ),
          ),
          _writer(c),
        ],
      ),
    );
  }

  Widget _bubble(int i) {
    final c = context.c, m = _messages[i];
    String by(int k) => k < 0 || k >= _messages.length ? '' : '${_messages[k]['senderEmail']}'.toLowerCase().trim();
    final mine = by(i) == _me, first = by(i - 1) != by(i), last = by(i + 1) != by(i);
    final at = DateTime.tryParse('${m['timestamp']}')?.toLocal(), spot = _place(m['text']), reply = m['replyTo'];
    final failed = m['_failed'] == true, name = '${m['sender'] ?? 'Someone'}';
    final ink = mine ? c.onAccent : c.ink, faint = mine ? c.onAccent.withValues(alpha: .72) : c.sub;
    const big = Radius.circular(20), small = Radius.circular(7);

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .74),
      padding: spot == null ? const EdgeInsets.fromLTRB(15, 10, 15, 11) : const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: mine ? c.accent : c.bg,
        border: mine ? null : Border.all(color: c.line, width: 1.5),
        borderRadius: BorderRadius.only(
          topLeft: big,
          topRight: big,
          bottomLeft: mine || !last ? big : small,
          bottomRight: mine && last ? small : big,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!mine && first)
            Padding(
              padding: EdgeInsets.fromLTRB(spot == null ? 0 : 9, spot == null ? 0 : 5, 0, 3),
              child: Text(name, style: T.of(14, 700, color: c.ink)),
            ),
          if (reply is Map)
            Container(
              margin: EdgeInsets.fromLTRB(spot == null ? 0 : 6, 2, spot == null ? 0 : 6, 7),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: mine ? c.onAccent.withValues(alpha: .16) : c.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RIcon(Ic.reply, size: 14, color: faint),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      '${reply['sender'] ?? 'Someone'}: ${_short(reply['text'])}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: T.of(14, 500, color: faint, height: 1.25),
                    ),
                  ),
                ],
              ),
            ),
          if (spot == null)
            Text('${m['text'] ?? ''}', style: T.of(17, 500, color: ink, height: 1.3))
          else
            _SharedPlace(spot, ink: ink),
        ],
      ),
    );

    Widget row = Padding(
      padding: EdgeInsets.only(top: first ? 10 : 3),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            SizedBox(
              width: 32,
              child: last ? Padding(padding: const EdgeInsets.only(bottom: 22), child: Avatar(name, size: 32)) : null,
            ),
            const SizedBox(width: 9),
          ],
          Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              failed ? Pressable(onTap: () => _again(m), label: 'Not sent. Try again', child: bubble) : bubble,
              if (failed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                  child: Text('Not sent. Tap to try again', style: T.of(13, 650, color: c.bad)),
                )
              else if (last && at != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                  child: Text(
                    m['_sending'] == true ? 'Sending' : clockLabel(at),
                    style: T.of(13, 450, color: c.sub, height: 1.25),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    // Only what was just written moves in; old messages are simply there
    if (at != null && DateTime.now().difference(at).inMilliseconds < 1600) {
      row = Arrive(from: 16, duration: Motion.base, child: row);
    }
    return SwipeToReply(
      key: ValueKey(m['_own'] ?? '${m['timestamp']}${m['senderEmail']}${m['text']}'),
      onReply: () => _reply(m),
      child: row,
    );
  }

  Widget _writer(Palette c) => Container(
    color: c.bg,
    padding: EdgeInsets.fromLTRB(
      14,
      8,
      14,
      MediaQuery.viewInsetsOf(context).bottom > 0 ? 10 : MediaQuery.paddingOf(context).bottom + 8,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSize(
          duration: Motion.fast,
          curve: Motion.out,
          alignment: Alignment.bottomCenter,
          child: _replyTo == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(left: 6, bottom: 4),
                  child: Row(
                    children: [
                      RIcon(Ic.reply, size: 18, color: c.sub),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Replying to ${_replyTo!['sender']}', style: T.of(14, 700, color: c.ink)),
                            Text(
                              _short(_replyTo!['text']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: T.small.copyWith(color: c.sub),
                            ),
                          ],
                        ),
                      ),
                      Pressable(
                        onTap: () => setState(() => _replyTo = null),
                        label: 'Stop replying',
                        child: SizedBox.square(
                          dimension: 44,
                          child: Center(child: RIcon(Ic.close, size: 18, color: c.sub)),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
                decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(25)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Focus(
                        onKeyEvent: (_, e) {
                          // A hardware keyboard sends with Enter, Shift+Enter makes a line
                          if (e is KeyDownEvent &&
                              e.logicalKey == LogicalKeyboardKey.enter &&
                              !HardwareKeyboard.instance.isShiftPressed) {
                            _send();
                            return KeyEventResult.handled;
                          }
                          return KeyEventResult.ignored;
                        },
                        child: TextField(
                          controller: _text,
                          focusNode: _focus,
                          minLines: 1,
                          maxLines: 5,
                          maxLength: kMaxMessageLength,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          textCapitalization: TextCapitalization.sentences,
                          style: T.of(17, 500, color: c.ink),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            contentPadding: const EdgeInsets.fromLTRB(18, 14, 6, 14),
                            border: InputBorder.none,
                            counterText: '',
                            hintText: 'Message',
                            hintStyle: T.of(17, 450, color: c.sub),
                          ),
                        ),
                      ),
                    ),
                    Pressable(
                      onTap: _sendPlace,
                      label: 'Send where I am',
                      child: SizedBox.square(
                        dimension: 50,
                        child: Center(child: _locating ? const Dots(size: 5) : RIcon(Ic.pin, size: 21, color: c.ink)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 9),
            RoundButton(Ic.send, label: 'Send', size: 50, fill: c.accent, ink: c.onAccent, onTap: _send),
          ],
        ),
      ],
    ),
  );
}

class _SharedPlace extends StatelessWidget {
  const _SharedPlace(this.at, {required this.ink});
  final LatLng at;
  final Color ink;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: () => launchUrl(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=${at.latitude},${at.longitude}'),
      mode: LaunchMode.externalApplication,
    ),
    label: 'Shared location, open in Maps',
    child: SizedBox(
      width: 250,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 140,
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: at,
                    initialZoom: 15,
                    backgroundColor: MapTiles.blank,
                    backgroundGridOptions: null,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    const MapTiles(),
                    MarkerLayer(markers: [spotMarker(at, start: true)]),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 9, 9, 7),
            child: Row(
              children: [
                RIcon(Ic.pin, size: 17, color: ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Shared location', style: T.of(15, 700, color: ink)),
                ),
                Text('© OpenStreetMap', style: T.of(11, 450, color: ink.withValues(alpha: .7))),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
