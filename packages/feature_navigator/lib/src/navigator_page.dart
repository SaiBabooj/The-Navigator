import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Navigator module entry point. Phase 0 static mock; live rooms land in Phase 2.
class NavigatorPage extends StatelessWidget {
  const NavigatorPage({super.key});

  static const _capabilities = [
    (Icons.wifi_tethering, 'Host a room and invite with a unique code'),
    (Icons.map_outlined, 'Shared minimal map HUD for every rider'),
    (Icons.admin_panel_settings_outlined, 'Host controls for the group'),
    (Icons.cloud_off_outlined, 'Offline convoy tracking (Phase 5)'),
  ];

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      title: 'Navigator',
      subtitle: 'Lead the ride, together',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Center(child: CompassMark(size: 110)),
          const SizedBox(height: 12),
          const Center(
            child: NavBadge(label: 'Ships in Phase 2', color: NavColors.ochreDeep),
          ),
          const SizedBox(height: 20),
          OrnamentalFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Host a Ride Room', style: NavTypography.displaySmall),
                const SizedBox(height: 6),
                const Text(
                  'You take the lead. Riders join with your code and '
                  'everyone follows the same road on one shared map.',
                  style: NavTypography.bodyMedium,
                ),
                const SizedBox(height: 16),
                const EngravedDivider(width: double.infinity),
                const SizedBox(height: 16),
                for (final (icon, label) in _capabilities)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(icon, size: 24, color: NavColors.sepiaInkSoft),
                        const SizedBox(width: 14),
                        Expanded(child: Text(label, style: NavTypography.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
