import 'package:flutter/material.dart';
import 'tokens.dart';

/// How a driver is willing to drive. The words and signs live here, so they
/// are the same when offering, filtering and booking.
enum RouteKind {
  nonstop('nonstop', 'Nonstop', 'Exact pickup and drop only', 'Exact pickup and drop'),
  shared('shared_start', 'Shared start', 'Same pickup, flexible drop', 'Flexible drop'),
  flexible('flexible', 'Flexible', 'Pickup and drop anywhere', 'Stop anywhere');

  const RouteKind(this.key, this.title, this.text, this.short);
  final String key, title, text, short;

  static RouteKind of(String? key) => values.firstWhere((k) => k.key == key, orElse: () => flexible);
}

/// A small drawing of the route. Without a kind: any route.
class RouteArt extends StatelessWidget {
  const RouteArt(this.kind, {super.key, this.color, this.width = 54});
  final RouteKind? kind;
  final Color? color;
  final double width;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(width, width * .44), painter: _ArtPainter(kind, color ?? context.c.ink));
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.kind, this.color);
  final RouteKind? kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 54);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = color;
    void at(double x, double y) => canvas.drawCircle(Offset(x, y), 4, dot);
    switch (kind) {
      case null:
        for (final y in [5.0, 12.0, 19.0]) {
          canvas.drawLine(Offset(3, y), Offset(51, y), line);
        }
      case RouteKind.nonstop:
        canvas.drawLine(const Offset(5, 12), const Offset(49, 12), line);
        at(5, 12);
        at(49, 12);
      case RouteKind.shared:
        canvas.drawPath(
          Path()
            ..moveTo(5, 12)
            ..lineTo(20, 12)
            ..cubicTo(28, 12, 28, 4.5, 37, 4.5)
            ..lineTo(49, 4.5)
            ..moveTo(20, 12)
            ..cubicTo(28, 12, 28, 19.5, 37, 19.5)
            ..lineTo(49, 19.5),
          line,
        );
        at(5, 12);
        at(49, 4.5);
        at(49, 19.5);
      case RouteKind.flexible:
        canvas.drawPath(
          Path()
            ..moveTo(5, 12)
            ..lineTo(49, 12)
            ..moveTo(12, 4)
            ..cubicTo(18, 4, 18, 12, 25, 12)
            ..moveTo(28, 12)
            ..cubicTo(35, 12, 35, 20, 42, 20),
          line,
        );
        at(5, 12);
        at(49, 12);
        at(12, 4);
        at(42, 20);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.kind != kind || old.color != color;
}
