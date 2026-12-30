import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models/saved_trip.dart';
import '../providers/map_providers.dart';
import '../providers/trip_planner_provider.dart';
import 'nav_snack.dart';
import 'parchment_sheet.dart';

class SavedTripsSheet extends ConsumerWidget {
  const SavedTripsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(savedTripsProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ParchmentSheetHeader(title: 'Saved trips', caption: 'Your charted routes'),
        Flexible(
          child: trips.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator(color: NavColors.rust)),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'Could not open your saved trips.',
                style: NavTypography.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
            data: (list) => list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Icon(Icons.bookmark_border, size: 44, color: NavColors.sepiaInkFaint),
                        SizedBox(height: 8),
                        Text('No saved trips yet.', style: NavTypography.bodyLarge),
                        SizedBox(height: 4),
                        Text(
                          'Plan a trip and tap Save trip to keep the route here.',
                          style: NavTypography.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _SavedTripTile(trip: list[index]),
                  ),
          ),
        ),
      ],
    );
  }
}

class _SavedTripTile extends ConsumerWidget {
  const _SavedTripTile({required this.trip});

  final SavedTrip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = trip.createdAt;
    final dateLabel = '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';

    return Container(
      decoration: BoxDecoration(
        color: NavColors.parchment,
        border: Border.all(color: NavColors.inkLineStrong, width: 1.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          ref.read(tripPlannerProvider.notifier).loadTrip(trip);
          showNavSnack(context, 'Loaded “${trip.name}” onto the map');
          Navigator.of(context).pop();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              const Icon(Icons.route, color: NavColors.rust, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.name,
                      style: NavTypography.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDistance(trip.route.distanceMeters)} · '
                      '${formatDuration(trip.route.durationSeconds)} · '
                      '${trip.places.length} stops · $dateLabel',
                      style: NavTypography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete trip',
                onPressed: () => _confirmDelete(context, ref),
                icon: const Icon(Icons.delete_outline, color: NavColors.rust),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: NavColors.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: NavColors.sepiaInk, width: 1.6),
        ),
        title: const Text('Delete trip?', style: NavTypography.accentTitle),
        content: Text(
          '“${trip.name}” will be removed from your saved trips.',
          style: NavTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('KEEP'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: NavColors.rust),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await ref.read(tripsRepositoryProvider).deleteTrip(trip.id);
    ref.invalidate(savedTripsProvider);
    if (context.mounted) showNavSnack(context, 'Deleted “${trip.name}”');
  }
}
