import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

/// Three-step primer: welcome, the four tools, permission expectations.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  static const _pageCount = 3;
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(appPreferencesProvider).markOnboardingSeen();
    if (mounted) context.go('/map');
  }

  void _next() {
    if (_index < _pageCount - 1) {
      _controller.nextPage(duration: NavMotion.medium, curve: NavMotion.enter);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      child: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (i) => setState(() => _index = i),
              children: const [
                _WelcomeStep(),
                _ToolsStep(),
                _PermissionsStep(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _pageCount; i++)
                        AnimatedContainer(
                          duration: NavMotion.medium,
                          curve: NavMotion.enter,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _index ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? NavColors.sepiaInk : NavColors.parchmentShade,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (_index < _pageCount - 1)
                        Expanded(
                          child: NavButton(
                            label: 'Skip',
                            variant: NavButtonVariant.ghost,
                            onPressed: _finish,
                          ),
                        )
                      else
                        const Spacer(),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: NavButton(
                          label: _index == _pageCount - 1 ? 'Start the Ride' : 'Next',
                          icon: _index == _pageCount - 1 ? Icons.two_wheeler : Icons.arrow_forward,
                          onPressed: _next,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepScroll extends StatelessWidget {
  const _StepScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    NavColors.parchmentLight.withValues(alpha: 0.9),
                    NavColors.ochre.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                  stops: const [0.35, 0.72, 1],
                ),
              ),
              child: const CompassMark(size: 148),
            ),
          ),
          const SizedBox(height: 20),
          const FadeSlideIn(
            delay: Duration(milliseconds: 70),
            child: Column(
              children: [
                Text(
                  'The Navigator',
                  style: NavTypography.displayLarge,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'CHARTS FOR THE OPEN ROAD',
                  style: NavTypography.accentLabel,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const FadeSlideIn(
            delay: Duration(milliseconds: 140),
            child: EngravedDivider(width: 210),
          ),
          const SizedBox(height: 18),
          const FadeSlideIn(
            delay: Duration(milliseconds: 200),
            child: Text(
              'Built for bikers and road travellers. '
              'Plan the ride, lead the group, and find fellow riders on the way.',
              style: NavTypography.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolsStep extends StatelessWidget {
  const _ToolsStep();

  static const _tools = [
    (Icons.map_outlined, 'Map', 'Plan trips and download maps for offline'),
    (Icons.explore_outlined, 'Navigator', 'Host a ride room with a shared live map'),
    (Icons.qr_code_2, 'QR Space', 'Join a ride with one scan or a code'),
    (Icons.people_alt_outlined, 'Request', 'Find riders near you and reach out'),
  ];

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SectionHeader(title: 'Four Tools', caption: 'One for every stretch of road'),
          const SizedBox(height: 16),
          for (var i = 0; i < _tools.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 50 * i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OrnamentalFrame(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: NavColors.sepiaInk.withValues(alpha: 0.08),
                          border: Border.all(color: NavColors.inkLineStrong, width: 1),
                        ),
                        child: Icon(_tools[i].$1, size: 24, color: NavColors.sepiaInk),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_tools[i].$2.toUpperCase(), style: NavTypography.labelLarge),
                            Text(_tools[i].$3, style: NavTypography.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PermissionsStep extends StatelessWidget {
  const _PermissionsStep();

  static const _items = [
    (
      Icons.my_location,
      'Location',
      'Used while riding to power live rooms and navigation. '
          'You decide when your position is shared.',
    ),
    (
      Icons.notifications_outlined,
      'Notifications',
      'Room invites, rider requests, and group alerts during the ride.',
    ),
    (
      Icons.battery_charging_full,
      'Battery',
      'For long rides, allow background activity so the group can still see you.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Before You Ride', caption: 'What the app will ask for and why'),
          const SizedBox(height: 16),
          for (var i = 0; i < _items.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 50 * i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF5A4227), NavColors.sepiaInk],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(color: Color(0x334A3620), offset: Offset(0, 2), blurRadius: 0),
                        ],
                      ),
                      child: Icon(_items[i].$1, size: 24, color: NavColors.parchmentLight),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_items[i].$2.toUpperCase(), style: NavTypography.labelLarge),
                          const SizedBox(height: 2),
                          Text(_items[i].$3, style: NavTypography.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          const Text(
            'Permissions are requested only when a feature needs them.',
            style: NavTypography.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
