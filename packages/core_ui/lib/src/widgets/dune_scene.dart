import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../fx.dart';

/// Living desert horizon: dawn or dusk sky, glowing sun, parallax dune ridges
/// and wind-blown sand streaks. Loops only while [NavFxScope] allows sand
/// effects; otherwise renders a still frame.
class DuneScene extends StatefulWidget {
  const DuneScene({
    super.key,
    this.height = 360,
    this.borderRadius = BorderRadius.zero,
    this.dusk = false,
    this.sunAlignment = const Alignment(0.42, -0.12),
    this.streaks = 1,
    this.phase,
  });

  final double height;
  final BorderRadius borderRadius;

  /// Dusk uses the deep desert-night sky (launch curtain); dawn is warm sand.
  final bool dusk;
  final Alignment sunAlignment;
  final double streaks;

  /// When set, the scene is driven by an external animation value (0–1)
  /// instead of its own looping controller.
  final double? phase;

  @override
  State<DuneScene> createState() => _DuneSceneState();
}

class _DuneSceneState extends State<DuneScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.phase != null) return;
    final fx = NavFxScope.of(context);
    if (fx.ambientEnabled) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fx = NavFxScope.of(context);

    Widget buildScene(double phase) {
      return CustomPaint(
        painter: DuneScenePainter(
          phase: phase,
          dusk: widget.dusk,
          sunAlignment: widget.sunAlignment,
          streaks: widget.streaks,
          light: fx.dimmed,
          still: widget.phase == null && !fx.ambientEnabled,
        ),
        child: const SizedBox.expand(),
      );
    }

    final Widget scene;
    if (widget.phase != null) {
      scene = buildScene(widget.phase!);
    } else {
      scene = AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => buildScene(_controller.value),
      );
    }
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(child: scene),
      ),
    );
  }
}

/// Paints the full dune horizon. [phase] is a 0–1 offset that continuously
/// drifts the ridges and wind streaks.
class DuneScenePainter extends CustomPainter {
  DuneScenePainter({
    required this.phase,
    this.dusk = false,
    this.sunAlignment = const Alignment(0.42, -0.12),
    this.streaks = 1,
    this.light = false,
    this.still = false,
  });

  final double phase;
  final bool dusk;
  final Alignment sunAlignment;
  final double streaks;
  final bool light;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final rect = Offset.zero & size;
    // Sky wash.
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dusk
            ? const [
                Color(0xFF14100D),
                Color(0xFF2A1C12),
                Color(0xFF8C4720),
                Color(0xFFD07A32),
              ]
            : const [
                Color(0xFFF9E8C2),
                Color(0xFFF2D39A),
                Color(0xFFE7B46C),
                Color(0xFFD9954E),
              ],
        stops: const [0.0, 0.42, 0.78, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, sky);

    // Sun and its glow.
    final sunCenter = Offset(
      w / 2 + sunAlignment.x * w / 2,
      h / 2 + sunAlignment.y * h / 2,
    );
    final glowRadius = math.max(w, h) * 0.52;
    final glowRect = Rect.fromCircle(center: sunCenter, radius: glowRadius);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (dusk ? const Color(0xFFFFD58A) : NavColors.sunCore)
                .withValues(alpha: 0.75),
            (dusk ? const Color(0xFFE08A3C) : NavColors.duneSun)
                .withValues(alpha: 0.38),
            Colors.transparent,
          ],
          stops: const [0.0, 0.42, 1.0],
        ).createShader(glowRect),
    );
    final pulse = still ? 0.0 : math.sin(phase * math.pi * 2) * h * 0.006;
    final sunRadius = math.min(w, h) * 0.105 + pulse;
    canvas.drawCircle(
      sunCenter,
      sunRadius,
      Paint()
        ..shader = RadialGradient(
          colors: dusk
              ? const [Color(0xFFFFE9B8), Color(0xFFFFC56E), Color(0xFFD9792E)]
              : const [Color(0xFFFFF6DC), Color(0xFFFFD98F), Color(0xFFE9A552)],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius)),
    );

    // Dune ridges, far to near. Far layers drift slower (parallax).
    final layers = <_DuneLayer>[
      _DuneLayer(
        baseline: 0.60,
        amplitude: 0.060,
        wavelength: 1.05,
        speed: 0.30,
        offset: 0.18,
        top: dusk ? const Color(0xFF7C4522) : const Color(0xFFE0AE68),
        bottom: dusk ? const Color(0xFF5E3319) : const Color(0xFFCF9350),
        crest: (dusk ? const Color(0xFFB8703A) : const Color(0xFFF4CF90)),
      ),
      _DuneLayer(
        baseline: 0.69,
        amplitude: 0.075,
        wavelength: 0.86,
        speed: 0.48,
        offset: 0.55,
        top: dusk ? const Color(0xFF5E3419) : const Color(0xFFC98A45),
        bottom: dusk ? const Color(0xFF44250F) : const Color(0xFFB07134),
        crest: (dusk ? const Color(0xFF93552B) : const Color(0xFFE4B36E)),
      ),
      _DuneLayer(
        baseline: 0.80,
        amplitude: 0.080,
        wavelength: 0.72,
        speed: 0.72,
        offset: 0.84,
        top: dusk ? const Color(0xFF3F220F) : const Color(0xFF9A622F),
        bottom: dusk ? const Color(0xFF2A160A) : const Color(0xFF7E4C22),
        crest: (dusk ? const Color(0xFF6B3A1B) : const Color(0xFFC38A4A)),
      ),
      _DuneLayer(
        baseline: 0.92,
        amplitude: 0.070,
        wavelength: 0.60,
        speed: 1.0,
        offset: 0.32,
        top: dusk ? const Color(0xFF24140A) : const Color(0xFF573617),
        bottom: dusk ? const Color(0xFF150C07) : const Color(0xFF3E2711),
        crest: (dusk ? const Color(0xFF4A2A13) : const Color(0xFF9C6B35)),
      ),
    ];

    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      final shift = still ? layer.offset : (layer.offset + phase * layer.speed);
      final topPath = _ridgePath(w, h, layer, shift);
      final fill = Path.from(topPath)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [layer.top, layer.bottom],
          ).createShader(
            Rect.fromLTRB(0, h * (layer.baseline - layer.amplitude), w, h),
          ),
      );
      // Sun-facing crest highlight.
      canvas.drawPath(
        topPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = layer.crest.withValues(alpha: 0.65),
      );
      // Wind streaks streaming off the crests.
      _paintStreaks(canvas, size, layer, i, shift);
    }

    // Dust motes drifting over the whole scene.
    if (!still) {
      _paintMotes(canvas, size);
    }
  }

  Path _ridgePath(double w, double h, _DuneLayer layer, double shift) {
    final path = Path();
    final wavelength = w * layer.wavelength;
    const steps = 36;
    for (var s = 0; s <= steps; s++) {
      final x = w * s / steps;
      final t = (x / wavelength) * math.pi * 2 + shift * math.pi * 2;
      final y = h *
          (layer.baseline -
              layer.amplitude *
                  (0.62 * math.sin(t) + 0.38 * math.sin(t * 0.52 + 1.25)));
      if (s == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  void _paintStreaks(
    Canvas canvas,
    Size size,
    _DuneLayer layer,
    int layerIndex,
    double shift,
  ) {
    final count = ((light ? 5 : 9) * streaks * (1 + layerIndex * 0.35)).round();
    if (count <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5;
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < count; i++) {
      final seed = (i * 0.618 + layerIndex * 0.271) % 1.0;
      final travel =
          still ? seed : (seed + shift * (0.55 + layerIndex * 0.08)) % 1.0;
      final x = travel * (w + 140) - 70;
      final crest = h * (layer.baseline - layer.amplitude * 0.72);
      final y = crest - (i % 4) * h * 0.024 - (seed * h * 0.03);
      final length = 18 + (i % 5) * 9 + layerIndex * 6;
      final lift = 5 + (i % 3) * 2.0;
      final alpha = (0.18 + (i % 4) * 0.07) * (light ? 0.7 : 1);
      paint
        ..color = layer.crest.withValues(alpha: alpha)
        ..strokeWidth = 1.2 + (i % 3) * 0.5;
      final path = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(
          x + length * 0.5,
          y - lift,
          x + length,
          y - lift * 0.35,
        );
      canvas.drawPath(path, paint);
    }
  }

  void _paintMotes(Canvas canvas, Size size) {
    final count = light ? 8 : 16;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final seed = (i * 0.377) % 1.0;
      final x = ((seed + phase * (0.2 + seed * 0.15)) % 1.0) * size.width;
      final y = size.height * (0.3 + ((i * 0.191) % 0.55)) +
          math.sin(phase * math.pi * 2 + i) * 6;
      paint.color = NavColors.sunCore.withValues(alpha: 0.35);
      canvas.drawCircle(Offset(x, y), 1.1 + (i % 3) * 0.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DuneScenePainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.dusk != dusk ||
        oldDelegate.sunAlignment != sunAlignment ||
        oldDelegate.streaks != streaks ||
        oldDelegate.light != light ||
        oldDelegate.still != still;
  }
}

class _DuneLayer {
  const _DuneLayer({
    required this.baseline,
    required this.amplitude,
    required this.wavelength,
    required this.speed,
    required this.offset,
    required this.top,
    required this.bottom,
    required this.crest,
  });

  final double baseline;
  final double amplitude;
  final double wavelength;
  final double speed;
  final double offset;
  final Color top;
  final Color bottom;
  final Color crest;
}

/// Static dune silhouette strip for page footers and empty states.
class DuneRidge extends StatelessWidget {
  const DuneRidge({
    super.key,
    this.height = 88,
    this.color = NavColors.duneShadow,
  });

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _DuneRidgePainter(color)),
    );
  }
}

class _DuneRidgePainter extends CustomPainter {
  const _DuneRidgePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    void layer(double base, double amp, double phase, double alpha) {
      final path = Path()..moveTo(0, h);
      const steps = 28;
      for (var s = 0; s <= steps; s++) {
        final x = w * s / steps;
        final t = (x / w) * math.pi * 2 * 1.6 + phase;
        final y = h *
            (base -
                amp * (0.65 * math.sin(t) + 0.35 * math.sin(t * 0.55 + 1.1)));
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: alpha));
    }

    layer(0.62, 0.26, 0.4, 0.22);
    layer(0.82, 0.24, 2.1, 0.36);
  }

  @override
  bool shouldRepaint(covariant _DuneRidgePainter oldDelegate) =>
      oldDelegate.color != color;
}
