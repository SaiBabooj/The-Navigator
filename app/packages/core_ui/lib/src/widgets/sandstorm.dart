import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../fx.dart';
import '../sound.dart';

/// Triggers a sandstorm sweep across the whole app. Attached to the app root.
class SandstormController extends ChangeNotifier {
  int _token = 0;

  int get token => _token;

  void sweep() {
    _token++;
    notifyListeners();
  }
}

class SandstormScope extends InheritedWidget {
  const SandstormScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final SandstormController controller;

  static SandstormController? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<SandstormScope>()?.controller;
  }

  @override
  bool updateShouldNotify(SandstormScope oldWidget) =>
      oldWidget.controller != controller;
}

/// Plays a sandstorm crossing if the rider has transitions enabled.
void playSandstorm(BuildContext context, {bool force = false}) {
  if (!force && !NavFxScope.read(context).sandstorms) return;
  SandstormScope.maybeOf(context)?.sweep();
  playNavCue(context, NavCue.sandstorm);
}

/// Full-screen overlay painting the sandstorm while it crosses.
class SandstormLayer extends StatefulWidget {
  const SandstormLayer({super.key, required this.controller});

  final SandstormController controller;

  @override
  State<SandstormLayer> createState() => _SandstormLayerState();
}

class _SandstormLayerState extends State<SandstormLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSweep);
  }

  @override
  void didUpdateWidget(SandstormLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSweep);
      widget.controller.addListener(_onSweep);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSweep);
    _progress.dispose();
    super.dispose();
  }

  void _onSweep() {
    if (!mounted) return;
    _progress.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final fx = NavFxScope.of(context);
    if (!fx.sandstorms) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) {
          final t = _progress.value;
          if (t == 0 || t == 1) return const SizedBox.shrink();
          return CustomPaint(
            painter: _SandstormPainter(progress: t, light: fx.dimmed),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _SandstormPainter extends CustomPainter {
  _SandstormPainter({required this.progress, required this.light});

  final double progress;
  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final rect = Offset.zero & size;
    final ease = progress * progress * (3 - 2 * progress);
    final envelope = math.sin(math.pi * progress).clamp(0.0, 1.0);
    final strength = light ? 0.6 : 1.0;
    final front = w * (-0.2 + 1.42 * ease);

    // Warm dust veil that blooms and clears with the crossing.
    canvas.drawRect(
      rect,
      Paint()
        ..color = NavColors.dust.withValues(alpha: 0.24 * envelope * strength),
    );

    // Rolling dust wall blobs along the front.
    final blobs = light ? 3 : 5;
    for (var i = 0; i < blobs; i++) {
      final seed = (i * 0.37 + 0.11) % 1.0;
      final cx = front + (seed - 0.5) * w * 0.42;
      final cy = h * (0.18 + ((i * 0.53) % 0.68));
      final radius = h * (0.26 + (i % 3) * 0.07);
      final blobRect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
      canvas.drawOval(
        blobRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              NavColors.dust.withValues(alpha: 0.5 * envelope * strength),
              NavColors.spice.withValues(alpha: 0.26 * envelope * strength),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(blobRect),
      );
    }

    // Wind streaks and grains racing ahead of the front.
    final streakPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final grainPaint = Paint();
    final streakCount = light ? 16 : 34;
    for (var i = 0; i < streakCount; i++) {
      final s1 = (i * 0.618) % 1.0;
      final s2 = (i * 0.371 + 0.17) % 1.0;
      final x = front + (s1 - 0.35) * w * 0.85;
      final y = h * s2;
      final length = 46 + (i % 5) * 26;
      final lift = 8 + (i % 4) * 4.0;
      streakPaint
        ..color = (i.isEven ? NavColors.parchmentLight : NavColors.dust)
            .withValues(alpha: (0.28 + (i % 3) * 0.1) * envelope * strength)
        ..strokeWidth = 1.1 + (i % 3) * 0.6;
      final path = Path()
        ..moveTo(x - length, y + lift)
        ..quadraticBezierTo(
          x - length * 0.45,
          y + lift * 0.2,
          x,
          y,
        );
      canvas.drawPath(path, streakPaint);
    }
    final grainCount = light ? 30 : 70;
    for (var i = 0; i < grainCount; i++) {
      final g1 = (i * 0.412 + 0.07) % 1.0;
      final g2 = (i * 0.213 + 0.23) % 1.0;
      final x = front + (g1 - 0.4) * w * 0.72;
      final y = h * g2;
      grainPaint.color = NavColors.duneSun
          .withValues(alpha: (0.3 + (i % 4) * 0.08) * envelope * strength);
      canvas.drawCircle(Offset(x, y), 1.0 + (i % 3) * 0.6, grainPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SandstormPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.light != light;
}
