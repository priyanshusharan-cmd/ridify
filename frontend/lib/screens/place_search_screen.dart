import 'dart:async';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../core/place.dart';
import '../services/location_service.dart';
import '../services/place_search_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'map_picker_screen.dart';

/// Type a place, use where you are, or point at it on the map.
class PlaceSearchScreen extends StatefulWidget {
  const PlaceSearchScreen({
    super.key,
    required this.hint,
    required this.pin,
    this.near,
    this.onPicked,
    this.withMap = true,
  });

  /// "Where to?"
  final String hint;

  /// What the spot is for, as in "Set as pickup".
  final String pin;

  /// Where the map opens.
  final LatLng? near;

  /// Called instead of closing with the place, when the next screen follows on.
  final ValueChanged<Place>? onPicked;
  final bool withMap;

  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState extends State<PlaceSearchScreen> {
  final _text = TextEditingController();
  Timer? _wait;
  List<Map<String, dynamic>> _found = [];
  bool _busy = false, _failed = false, _asked = false, _locating = false;
  // Ignores answers to older questions that arrive after newer ones
  int _turn = 0;

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String value) {
    _wait?.cancel();
    final q = value.trim();
    if (q.length < 3) {
      _turn++;
      return setState(() {
        _found = [];
        _busy = _failed = _asked = false;
      });
    }
    setState(() => _busy = true);
    _wait = Timer(const Duration(milliseconds: 450), () => _search(q));
  }

  Future<void> _search(String q) async {
    final turn = ++_turn;
    var found = <Map<String, dynamic>>[], failed = false;
    try {
      found = await PlaceSearchService.searchAddress(q);
    } catch (e) {
      debugPrint('Place search: $e');
      failed = true;
    }
    if (!mounted || turn != _turn) return;
    setState(() {
      _found = found;
      _failed = failed;
      _busy = false;
      _asked = true;
    });
  }

  void _done(Place p) {
    FocusScope.of(context).unfocus();
    widget.onPicked == null ? Navigator.pop(context, p) : widget.onPicked!(p);
  }

  Future<void> _here() async {
    if (_locating) return;
    setState(() => _locating = true);
    final p = await LocationService.getCurrentPosition();
    final name = p == null ? null : await LocationService.reverseGeocode(p.latitude, p.longitude);
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) return Toast.bad(context, 'Turn on location for Ridify in Settings to use this.');
    _done(Place(name ?? 'Current location', LatLng(p.latitude, p.longitude)));
  }

  Future<void> _onMap() async {
    FocusScope.of(context).unfocus();
    final p = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(pin: widget.pin, start: widget.near),
      ),
    );
    if (p != null && mounted) _done(p);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(kGutter, MediaQuery.paddingOf(context).top + 8, kGutter, 8),
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                border: Border.all(color: c.ink, width: 1.5),
                borderRadius: BorderRadius.circular(Corner.card),
              ),
              child: Row(
                children: [
                  Pressable(
                    onTap: () => Navigator.maybePop(context),
                    label: 'Back',
                    child: SizedBox(
                      width: 54,
                      height: 60,
                      child: Center(child: RIcon(Ic.back, size: 22, color: c.ink)),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      autofocus: true,
                      autocorrect: false,
                      onChanged: _typed,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (v) {
                        _wait?.cancel();
                        if (v.trim().length >= 3) _search(v.trim());
                      },
                      style: T.of(19, 650, color: c.ink),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: widget.hint,
                        hintStyle: T.of(19, 450, color: c.sub),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 54,
                    child: Swap(
                      child: _busy
                          ? const Dots(key: ValueKey('busy'), size: 6)
                          : _text.text.isEmpty
                          ? const SizedBox.shrink()
                          : Pressable(
                              key: const ValueKey('clear'),
                              label: 'Clear',
                              onTap: () {
                                _text.clear();
                                _typed('');
                              },
                              child: SizedBox.square(
                                dimension: 54,
                                child: Center(child: RIcon(Ic.close, size: 20, color: c.sub)),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(kGutter, 4, kGutter, MediaQuery.paddingOf(context).bottom + 20),
              children: [
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
                    child: Text(
                      widget.withMap
                          ? 'Search isn’t working right now. Try again, or choose the spot on the map.'
                          : 'Search isn’t working right now. Try again in a moment.',
                      style: T.body.copyWith(color: c.sub),
                    ),
                  )
                else if (_asked && !_busy && _found.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
                    child: Text(
                      'Nothing found for “${_text.text.trim()}”. Check the spelling or try a landmark nearby.',
                      style: T.body.copyWith(color: c.sub),
                    ),
                  ),
                for (final f in _found) ...[
                  _Row(
                    icon: Ic.pin,
                    title: f['title'] as String,
                    text: f['subtitle'] as String,
                    onTap: () {
                      PlaceSearchService.setBias(f['lat'], f['lon']);
                      _done(Place(f['display_name'] as String, LatLng(f['lat'], f['lon'])));
                    },
                  ),
                  const Padding(padding: EdgeInsets.only(left: 58), child: Line()),
                ],
                _Row(icon: Ic.locate, title: 'Use where I am now', busy: _locating, onTap: _here),
                if (widget.withMap) ...[
                  const Padding(padding: EdgeInsets.only(left: 58), child: Line()),
                  _Row(icon: Ic.map, title: 'Choose on the map', onTap: _onMap),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.text = '', required this.onTap, this.busy = false});
  final Ic icon;
  final String title, text;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      scale: .99,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.soft, shape: BoxShape.circle),
              child: RIcon(icon, size: 20, color: c.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.of(17, 650, color: c.ink, height: 1.25),
                  ),
                  if (text.isNotEmpty)
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.small.copyWith(color: c.sub),
                    ),
                ],
              ),
            ),
            if (busy) const Padding(padding: EdgeInsets.only(left: 10), child: Dots(size: 6)),
          ],
        ),
      ),
    );
  }
}
