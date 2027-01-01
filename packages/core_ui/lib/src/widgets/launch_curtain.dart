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
  static const _total = Duration(milliseconds: 2600);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _total,
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatus);
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onFinished();
  }

  void _skip() {
    if (_controller.status == AnimationStatus.completed) return;
    _controller.animateTo(
      1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  double _seg(double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    final t = _controller.value;
    if (t <= begin) return 0;
    if (t >= end) return 1;
    return curve.transform((t - begin) / (end - begin));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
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
                                            NavColors.spice
                                                .withValues(alpha: 0.12),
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
                                        color: NavColors.spice
                                            .withValues(alpha: 0.65),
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
      },
    );
  }
}
