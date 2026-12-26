import 'package:flutter/material.dart';
import '../ui/film.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/tokens.dart';

/// The last screen of a ride: a drive into the hills, then the numbers.
class DonePage extends StatelessWidget {
  const DonePage({super.key, required this.title, required this.sub, required this.cards, required this.foot});
  final String title, sub;
  final List<Widget> cards;
  final Widget foot;

  static const _ratio = 1320 / 1590;

  @override
  Widget build(BuildContext context) {
    final c = context.c, screen = MediaQuery.sizeOf(context), top = MediaQuery.paddingOf(context).top;
    final film = screen.width / _ratio;
    return PopScope(
      canPop: false,
      // Back means home, never into the finished ride
      onPopInvokedWithResult: (done, _) => done ? null : Navigator.of(context).popUntil((r) => r.isFirst),
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -56,
                      height: film,
                      child: const LoopFilm('done', ratio: _ratio, label: 'A car driving into the mountains'),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -1,
                      height: top + 150,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [.3, 1],
                            colors: [c.bg, c.bg.withValues(alpha: 0)],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: film - 166,
                      height: 111,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [c.bg.withValues(alpha: 0), c.bg],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(22, top + 34, 22, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Arrive(
                            child: Semantics(
                              header: true,
                              child: Text(title, style: T.of(48, 780, color: c.ink, height: 1.05, track: -.04)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Arrive(
                            delay: const Duration(milliseconds: 60),
                            child: Text(sub, style: T.of(17, 550, color: c.ink)),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, film - 92, 16, 24),
                      child: Arrive(
                        delay: const Duration(milliseconds: 140),
                        from: 28,
                        child: Column(
                          children: [
                            for (final (i, w) in cards.indexed) ...[if (i > 0) const SizedBox(height: 12), w],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Foot(child: foot),
          ],
        ),
      ),
    );
  }
}

/// A number with what it is above it.
class Fact extends StatelessWidget {
  const Fact(this.label, this.value, {super.key});
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: T.small.copyWith(color: context.c.sub)),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: T.of(21, 750, color: context.c.ink, height: 1.2, track: -.02, figures: true)),
      ),
    ],
  );
}

/// "1 h 12 min"
String lasted(int minutes) =>
    minutes < 60 ? '$minutes min' : '${minutes ~/ 60} h${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}';

/// Whole minutes between two server times, or null when one is missing.
int? minutesBetween(Object? from, Object? to) {
  final a = DateTime.tryParse('$from'), b = DateTime.tryParse('$to');
  return a == null || b == null ? null : b.difference(a).inMinutes.clamp(0, 100000);
}
