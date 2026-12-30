import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../colors.dart';

/// Line-art compass rose used as the app's cartographic signature.
class CompassMark extends StatelessWidget {
  const CompassMark({super.key, this.size = 96, this.color = NavColors.sepiaInk});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CompassPainter(color),
    );
  }
}

class _CompassPainter extends CustomPainter {
  _CompassPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.028;

    canvas.drawCircle(center, radius * 0.92, line);
    canvas.drawCircle(center, radius * 0.80, line..strokeWidth = radius * 0.015);

    // Tick ring
    final tick = Paint()
      ..color = color
      ..strokeWidth = radius * 0.018;
    for (var i = 0; i < 32; i++) {
      final angle = i * math.pi / 16;
      final outer = radius * 0.92;
      final inner = radius * (i % 4 == 0 ? 0.84 : 0.88);
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * inner,
        center + Offset(math.cos(angle), math.sin(angle)) * outer,
        tick,
      );
    }

    // 8-point star: long cardinals, short intercardinals
    final fill = Paint()..color = color;
    final half = radius * 0.085;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 - math.pi / 2;
      final tip = center + Offset(math.cos(angle), math.sin(angle)) * radius * (i.isEven ? 0.74 : 0.52);
      final leftAngle = angle + math.pi / 2;
      final left = center + Offset(math.cos(leftAngle), math.sin(leftAngle)) * half;
      final right = center + Offset(math.cos(leftAngle), math.sin(leftAngle)) * -half;
      final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(center.dx, center.dy)
        ..close();
      canvas.drawPath(path, fill);
      final shade = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(center.dx, center.dy)
        ..close();
      canvas.drawPath(shade, Paint()..color = color.withValues(alpha: 0.45));
    }

    canvas.drawCircle(center, radius * 0.07, fill);
    canvas.drawCircle(center, radius * 0.035, Paint()..color = NavColors.parchment);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) => oldDelegate.color != color;
}
