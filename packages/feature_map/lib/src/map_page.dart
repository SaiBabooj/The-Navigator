import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Map module entry point. Phase 0 static mock; real features land in Phase 1.
class MapPage extends StatelessWidget {
  const MapPage({super.key});

  static const _capabilities = [
    (Icons.search, 'Search places and waypoints'),
    (Icons.route, 'Plan trips with turn-by-turn routes'),
    (Icons.download_for_offline, 'Download offline map regions'),
    (Icons.bookmarks_outlined, 'Saved trips for later'),
  ];

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      title: 'Map',
      subtitle: 'Trip planning & offline maps',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Center(child: CompassMark(size: 110)),
          const SizedBox(height: 12),
          const Center(
            child: NavBadge(label: 'Ships in Phase 1', color: NavColors.ochreDeep),
          ),
          const SizedBox(height: 20),
          OrnamentalFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Chart Your Route', style: NavTypography.displaySmall),
                const SizedBox(height: 6),
                const Text(
                  'Plan the ride, store the route, and carry your maps '
                  'where the signal ends.',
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
