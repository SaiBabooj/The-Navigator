import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      _controller.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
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
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pageCount; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _index ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _index ? NavColors.sepiaInk : NavColors.parchmentShade,
                          borderRadius: BorderRadius.circular(2),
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
                        icon: _index == _pageCount - 1 ? Icons.two_wheeler : null,
                        onPressed: _next,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CompassMark(size: 150),
          SizedBox(height: 24),
          Text('The Navigator', style: NavTypography.displayLarge, textAlign: TextAlign.center),
          SizedBox(height: 8),
          Text('CHARTS FOR THE OPEN ROAD', style: NavTypography.accentLabel, textAlign: TextAlign.center),
          SizedBox(height: 24),
          EngravedDivider(width: 200),
          SizedBox(height: 24),
          Text(
            'Built for bikers and road travellers. '
            'Plan the ride, lead the group, and find fellow riders on the way.',
            style: NavTypography.bodyLarge,
            textAlign: TextAlign.center,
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SectionHeader(title: 'Four Tools', caption: 'One for every stretch of road'),
          const SizedBox(height: 20),
          for (final (icon, name, blurb) in _tools)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: OrnamentalFrame(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(icon, size: 32, color: NavColors.sepiaInk),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name.toUpperCase(), style: NavTypography.labelLarge),
                          Text(blurb, style: NavTypography.bodySmall),
                        ],
                      ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Before You Ride', caption: 'What the app will ask for and why'),
          const SizedBox(height: 20),
          for (final (icon, name, blurb) in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      border: Border.all(color: NavColors.sepiaInk, width: 1.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(icon, size: 24, color: NavColors.sepiaInk),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.toUpperCase(), style: NavTypography.labelLarge),
                        const SizedBox(height: 2),
                        Text(blurb, style: NavTypography.bodySmall),
                      ],
                    ),
                  ),
                ],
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
