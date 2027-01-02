import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../colors.dart';

/// Aged-paper backdrop: radial parchment wash, fine fibre grain and a soft
/// edge vignette. Cheap to build and fully deterministic (no assets).
class ParchmentBackground extends StatelessWidget {
  const ParchmentBackground({
    super.key,
    required this.child,
    this.showVignette = true,
  });

  final Widget child;
  final bool showVignette;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.25, -0.55),
                radius: 1.45,
                colors: [
                  NavColors.parchmentLight,
                  NavColors.parchment,
                  NavColors.parchmentDark,
                ],
                stops: [0.0, 0.62, 1.0],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: ParchmentGrainPainter()),
          ),
        ),
        if (showVignette)
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 1.05,
                    colors: [Colors.transparent, Color(0x336E5638)],
                    stops: [0.68, 1.0],
                  ),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

/// Deterministic paper fibre strokes. Repaints only when the box resizes.
class ParchmentGrainPainter extends CustomPainter {
  const ParchmentGrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(1729);
    final fibre = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.9;
    final count = (size.width * size.height / 9000).clamp(36, 160).round();
    for (var i = 0; i < count; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final length = 5 + random.nextDouble() * 12;
      final angle = random.nextDouble() * math.pi;
      fibre.color = NavColors.sepiaInk
          .withValues(alpha: 0.02 + random.nextDouble() * 0.025);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + math.cos(angle) * length, y + math.sin(angle) * length),
        fibre,
      );
    }
    final speck = Paint()..color = NavColors.sepiaInk.withValues(alpha: 0.045);
    for (var i = 0; i < count ~/ 4; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        0.7 + random.nextDouble() * 0.6,
        speck,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ParchmentGrainPainter oldDelegate) => false;
}

/// Antique corner flourishes drawn around the edges of a box.
class OrnamentalCorners extends StatelessWidget {
  const OrnamentalCorners({
    super.key,
    required this.child,
    this.inset = 10,
    this.length = 26,
    this.color = NavColors.sepiaInkSoft,
  });

  final Widget child;
  final double inset;
  final double length;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          child: CustomPaint(
            painter: _CornerPainter(inset: inset, length: length, color: color),
          ),
        ),
      ],
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({
    required this.inset,
    required this.length,
    required this.color,
  });

  final double inset;
  final double length;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final accent = Paint()..color = color.withValues(alpha: 0.55);

    void corner(Offset origin, double sx, double sy) {
      final path = Path()
        ..moveTo(origin.dx + sx * length, origin.dy)
        ..lineTo(origin.dx + sx * 6, origin.dy)
        ..quadraticBezierTo(origin.dx, origin.dy, origin.dx, origin.dy + sy * 6)
        ..lineTo(origin.dx, origin.dy + sy * length);
      canvas.drawPath(path, line);
      final diamond = Path()
        ..moveTo(origin.dx + sx * 10, origin.dy + sy * 3.5)
        ..lineTo(origin.dx + sx * 13.5, origin.dy + sy * 7)
        ..lineTo(origin.dx + sx * 10, origin.dy + sy * 10.5)
        ..lineTo(origin.dx + sx * 6.5, origin.dy + sy * 7)
        ..close();
      canvas.drawPath(diamond, accent);
    }

    corner(Offset(inset, inset), 1, 1);
    corner(Offset(size.width - inset, inset), -1, 1);
    corner(Offset(inset, size.height - inset), 1, -1);
    corner(Offset(size.width - inset, size.height - inset), -1, -1);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) =>
      oldDelegate.inset != inset ||
      oldDelegate.length != length ||
      oldDelegate.color != color;
}
