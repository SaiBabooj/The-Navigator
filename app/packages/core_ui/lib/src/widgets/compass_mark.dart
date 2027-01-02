import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../typography.dart';

/// Line-art compass rose used as the app's cartographic signature.
class CompassMark extends StatelessWidget {
  const CompassMark({
    super.key,
    this.size = 96,
    this.color = NavColors.sepiaInk,
  });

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
      ..strokeWidth = radius * 0.03;

    final showLetters = radius >= 26;

    canvas.drawCircle(center, radius * 0.95, line);
    canvas.drawCircle(
      center,
      radius * 0.87,
      line..strokeWidth = radius * 0.018,
    );

    // Degree ticks between the two rings.
    final tick = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..strokeWidth = radius * 0.02;
    for (var i = 0; i < 48; i++) {
      final angle = i * math.pi / 24;
      final outer = radius * 0.95;
      final inner = radius * (i % 6 == 0 ? 0.87 : 0.91);
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * inner,
        center + Offset(math.cos(angle), math.sin(angle)) * outer,
        tick,
      );
    }

    // 8-point star: cardinal points long, intercardinal points short.
    final fill = Paint()..color = color;
    final shade = Paint()..color = color.withValues(alpha: 0.4);
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.022;
    final innerRadius = radius * (showLetters ? 0.53 : 0.66);
    final outerRadius = radius * (showLetters ? 0.64 : 0.78);
    final half = radius * 0.085;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 - math.pi / 2;
      final reach = i.isEven ? outerRadius : innerRadius;
      final tip = center + Offset(math.cos(angle), math.sin(angle)) * reach;
      final wing = angle + math.pi / 2;
      final left = center + Offset(math.cos(wing), math.sin(wing)) * half;
      final right = center + Offset(math.cos(wing), math.sin(wing)) * -half;
      final lit = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(center.dx, center.dy)
        ..close();
      final shaded = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(center.dx, center.dy)
        ..close();
      canvas.drawPath(lit, fill);
      canvas.drawPath(shaded, shade);
      canvas.drawPath(shaded, outline);
    }

    // Cardinal letters, upright and clear.
    if (showLetters) {
      const labels = ['N', 'E', 'S', 'W'];
      for (var i = 0; i < 4; i++) {
        final angle = i * math.pi / 2 - math.pi / 2;
        final painter = TextPainter(
          text: TextSpan(
            text: labels[i],
            style: TextStyle(
              fontFamily: NavTypography.accent,
              fontSize: radius * 0.2,
              fontWeight: FontWeight.w700,
              color: color.withValues(alpha: 0.85),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final pos =
            center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.755;
        painter.paint(
          canvas,
          pos - Offset(painter.width / 2, painter.height / 2),
        );
      }
    }

    canvas.drawCircle(center, radius * 0.075, fill);
    canvas.drawCircle(
      center,
      radius * 0.036,
      Paint()..color = NavColors.parchment,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.color != color;
}
