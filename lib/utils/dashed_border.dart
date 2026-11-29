import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Zeichnet einen gestrichelten Rahmen mit runden Ecken um ein Kind-Widget
/// (Karte "Freie Stunde").
class DashedBorder extends StatelessWidget {
  const DashedBorder({super.key, required this.child, this.radius = 12});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: Theme.of(context).colorScheme.outlineVariant,
        radius: radius,
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  static const double dashWidth = 6;
  static const double gapWidth = 4;
  static const double strokeWidth = 1.2;

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gapWidth;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
