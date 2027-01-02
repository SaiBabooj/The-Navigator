import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Landing overview reached from the brand chips: lists every surface and
/// jumps straight into the matching shell tab.
class StartPage extends StatelessWidget {
  const StartPage({super.key});

  static const _segments = [
    (
      '/home',
      Icons.home_outlined,
      'Home',
      'Your launchpad: live ride, recent trips and quick actions',
    ),
    (
      '/map',
      Icons.map_outlined,
      'Map',
      'Plan trips, search places and download maps for offline',
    ),
    (
      '/navigator',
      Icons.two_wheeler_outlined,
      'Ride',
      'Host a ride room with a shared live map',
    ),
    (
      '/qr-space',
      Icons.qr_code_2,
      'Scan',
      'Join a ride with one scan or a code',
    ),
    (
      '/request',
      Icons.people_alt_outlined,
      'Riders',
      'Find riders near you and reach out',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      title: 'Start',
      subtitle: 'Your road kit',
      showBack: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _segments.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 50 * i),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _SegmentCard(
                          icon: _segments[i].$2,
                          title: _segments[i].$3,
                          description: _segments[i].$4,
                          onTap: () => context.go(_segments[i].$1),
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  const DuneRidge(height: 74),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentCard extends StatelessWidget {
  const _SegmentCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.97,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [NavColors.parchmentLight, NavColors.parchment],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: NavColors.sepiaInk, width: 1.3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2E3C2A18),
              offset: Offset(0, 4),
              blurRadius: 12,
              spreadRadius: -4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: NavColors.rust.withValues(alpha: 0.12),
                        border: Border.all(
                          color: NavColors.inkLineStrong,
                          width: 1,
                        ),
                      ),
                      child: Icon(icon, size: 25, color: NavColors.rust),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.toUpperCase(),
                            style: NavTypography.labelLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(description, style: NavTypography.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: NavColors.sepiaInkSoft,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
