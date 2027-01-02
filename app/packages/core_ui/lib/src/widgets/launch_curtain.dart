import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../colors.dart';
import '../motion.dart';
import '../typography.dart';
import 'compass_mark.dart';
import 'dune_scene.dart';

/// Cinematic cold-start curtain: night desert, rising sun glow, compass and
/// title reveal, then a smooth lift away to reveal the app. Tap to skip.
class LaunchCurtain extends StatefulWidget {
  const LaunchCurtain({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<LaunchCurtain> createState() => _LaunchCurtainState();
}

class _LaunchCurtainState extends State<LaunchCurtain>
    with SingleTickerProviderStateMixin {
  static const _totalMs = 2600;
  static const _skipMs = 160;
  // Frame timestamps can jump right after Flutter's warm-up frame on a cold
  // start, which would fast-forward an AnimationController and finish the
  // curtain before it is ever seen. Cap each tick's contribution instead.
  static const _maxTickMs = 100;

  late final Ticker _ticker = createTicker(_onTick);
  double _progress = 0;
  int _lastTickMs = 0;
  int _elapsedMs = 0;
  int? _skipFromMs;
  double _skipFromProgress = 0;

  @override
  void initState() {
    super.initState();
    // Start once the first frame is on screen so cold-start hitches can't
    // eat into the curtain before the rider ever sees it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ticker.start();
    });
  }

  void _onTick(Duration elapsed) {
    final ms = elapsed.inMilliseconds;
    final delta = (ms - _lastTickMs).clamp(0, _maxTickMs);
    _lastTickMs = ms;
    _elapsedMs += delta;

    final double next;
    final skipFrom = _skipFromMs;
    if (skipFrom != null) {
      next = (_skipFromProgress + (_elapsedMs - skipFrom) / _skipMs)
          .clamp(0.0, 1.0);
    } else {
      next = (_elapsedMs / _totalMs).clamp(0.0, 1.0);
    }

    if (next >= 1.0) {
      _ticker.stop();
      if (_progress != 1.0) setState(() => _progress = 1.0);
      widget.onFinished();
      return;
    }
    if (next != _progress) setState(() => _progress = next);
  }

  void _skip() {
    if (_skipFromMs != null || _progress >= 1.0) return;
    _skipFromMs = _elapsedMs;
    _skipFromProgress = _progress;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double _seg(double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    final t = _progress;
    if (t <= begin) return 0;
    if (t >= end) return 1;
    return curve.transform((t - begin) / (end - begin));
  }

  @override
  Widget build(BuildContext context) {
    final appear = _seg(0.0, 0.55);
    final compassIn = _seg(0.0, 0.58, NavMotion.pop).clamp(0.0, 1.0);
    final titleIn = _seg(0.12, 0.52);
    final tagIn = _seg(0.3, 0.68);
    final hintIn = _seg(0.55, 0.82);
    final exit = _seg(0.86, 1.0, NavMotion.exit);

    return Opacity(
      opacity: (1 - exit).clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 1 + 0.05 * exit,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final sceneHeight = h * 0.6;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: NavColors.night),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: sceneHeight,
                    child: DuneScene(
                      height: sceneHeight,
                      dusk: true,
                      phase: appear * 2.2,
                      streaks: 1.5,
                      sunAlignment: const Alignment(0, 0.42),
                    ),
                  ),
                  // Soft night vignette over the horizon edges.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            NavColors.night.withValues(alpha: 0.55),
                            Colors.transparent,
                            Colors.transparent,
                            NavColors.night.withValues(alpha: 0.5),
                          ],
                          stops: const [0.0, 0.25, 0.72, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: h * 0.18,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: compassIn,
                          child: Transform.rotate(
                            angle: -0.65 * (1 - compassIn),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 164,
                                  height: 164,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        NavColors.duneSun
                                            .withValues(alpha: 0.32),
                                        NavColors.spice.withValues(alpha: 0.12),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.55, 1.0],
                                    ),
                                  ),
                                ),
                                const CompassMark(
                                  size: 88,
                                  color: NavColors.parchmentLight,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Opacity(
                          opacity: titleIn,
                          child: Transform.translate(
                            offset: Offset(0, 18 * (1 - titleIn)),
                            child: Text(
                              'THE NAVIGATOR',
                              textAlign: TextAlign.center,
                              style: NavTypography.displayLarge.copyWith(
                                fontSize: 46,
                                letterSpacing: 5 + 6 * titleIn,
                                color: NavColors.parchmentLight,
                                shadows: [
                                  Shadow(
                                    color:
                                        NavColors.spice.withValues(alpha: 0.65),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: tagIn,
                          child: Text(
                            'CHARTS FOR THE OPEN ROAD',
                            textAlign: TextAlign.center,
                            style: NavTypography.accentLabel.copyWith(
                              color: NavColors.duneSun,
                              fontSize: 11.5,
                              letterSpacing: 3.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Opacity(
                          opacity: tagIn * 0.8,
                          child: Container(
                            width: (w * 0.32) * (0.4 + 0.6 * tagIn),
                            height: 1.2,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  NavColors.duneSun.withValues(alpha: 0.75),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Opacity(
                          opacity: hintIn * 0.55,
                          child: Text(
                            'TAP TO SKIP',
                            textAlign: TextAlign.center,
                            style: NavTypography.caption.copyWith(
                              color: NavColors.parchmentLight,
                              letterSpacing: 2.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
