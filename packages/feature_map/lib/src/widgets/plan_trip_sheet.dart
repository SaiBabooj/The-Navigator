import 'dart:async';

import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models/trip_place.dart';
import '../models/trip_route.dart';
import '../providers/trip_planner_provider.dart';
import 'nav_snack.dart';
import 'parchment_sheet.dart';
import 'place_search_view.dart';

class PlanTripSheet extends ConsumerStatefulWidget {
  const PlanTripSheet({super.key});

  @override
  ConsumerState<PlanTripSheet> createState() => _PlanTripSheetState();
}

class _PlanTripSheetState extends ConsumerState<PlanTripSheet> {
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final planner = ref.watch(tripPlannerProvider);

    if (_searching) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ParchmentSheetHeader(
            title: 'Add a stop',
            caption: 'Stop ${planner.places.length + 1}',
            trailing: TextButton(
              onPressed: () => setState(() => _searching = false),
              child: const Text('BACK TO TRIP'),
            ),
          ),
          Expanded(
            child: PlaceSearchView(
              onSelected: (place) {
                ref.read(tripPlannerProvider.notifier).addPlace(place);
                setState(() => _searching = false);
              },
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ParchmentSheetHeader(
          title: 'Plan trip',
          caption: planner.places.isEmpty
              ? 'Add stops to chart a route'
              : '${planner.places.length} stop${planner.places.length == 1 ? '' : 's'}',
          trailing: planner.places.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear trip',
                  onPressed: () => ref.read(tripPlannerProvider.notifier).clear(),
                  icon: const Icon(Icons.delete_sweep_outlined, color: NavColors.rust),
                ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            children: [
              if (planner.places.isEmpty)
                _EmptyStops(onAdd: () => setState(() => _searching = true))
              else ...[
                for (var i = 0; i < planner.places.length; i++)
                  _StopTile(
                    index: i,
                    place: planner.places[i],
                    onRemove: () => ref.read(tripPlannerProvider.notifier).removePlaceAt(i),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _searching = true),
                    icon: const Icon(Icons.add_location_alt_outlined, color: NavColors.sepiaInk),
                    label: const Text('ADD STOP', style: NavTypography.labelMedium),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              ..._buildRouteSection(context, planner),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRouteSection(BuildContext context, TripPlannerState planner) {
    if (planner.status == TripPlanStatus.routing) {
      return const [
        Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: NavColors.rust),
            ),
            SizedBox(width: 12),
            Text('Charting the route…', style: NavTypography.bodyMedium),
          ],
        ),
      ];
    }

    final route = planner.route;
    if (route != null && planner.status == TripPlanStatus.ready) {
      return [
        const EngravedDivider(width: double.infinity),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _Stat(label: 'Distance', value: formatDistance(route.distanceMeters))),
            const SizedBox(width: 10),
            Expanded(child: _Stat(label: 'Ride time', value: formatDuration(route.durationSeconds))),
          ],
        ),
        const SizedBox(height: 14),
        NavButton(
          label: 'Save trip',
          icon: Icons.bookmark_add_outlined,
          onPressed: () => unawaited(_saveTrip(context, planner)),
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Turn by turn', caption: 'Stored with the route for offline riding'),
        const SizedBox(height: 10),
        for (var i = 0; i < route.steps.length; i++)
          _StepTile(index: i, step: route.steps[i]),
      ];
    }

    return [
      if (planner.status == TripPlanStatus.error && planner.error != null) ...[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: NavColors.rust.withValues(alpha: 0.1),
            border: Border.all(color: NavColors.rust, width: 1.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: NavColors.rust),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  planner.error!,
                  style: NavTypography.bodySmall.copyWith(
                    color: NavColors.rust,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      NavButton(
        label: 'Build route',
        icon: Icons.alt_route,
        onPressed: planner.canBuildRoute
            ? () => unawaited(ref.read(tripPlannerProvider.notifier).buildRoute())
            : null,
      ),
      if (planner.places.length < 2) ...[
        const SizedBox(height: 8),
        const Text(
          'Add at least two stops to build a route.',
          style: NavTypography.caption,
          textAlign: TextAlign.center,
        ),
      ],
    ];
  }

  Future<void> _saveTrip(BuildContext context, TripPlannerState planner) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _SaveTripDialog(
        initialName: planner.name.isNotEmpty ? planner.name : planner.suggestedName,
      ),
    );
    if (name == null || name.trim().isEmpty) return;

    try {
      await ref.read(tripPlannerProvider.notifier).saveTrip(name);
      if (!context.mounted) return;
      showNavSnack(context, 'Saved “${name.trim()}” to your trips');
    } catch (_) {
      if (!context.mounted) return;
      showNavSnack(context, 'Could not save the trip', error: true);
    }
  }
}

class _SaveTripDialog extends StatefulWidget {
  const _SaveTripDialog({required this.initialName});

  final String initialName;

  @override
  State<_SaveTripDialog> createState() => _SaveTripDialogState();
}

class _SaveTripDialogState extends State<_SaveTripDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: NavColors.parchmentLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: NavColors.sepiaInk, width: 1.6),
      ),
      title: const Text('Save trip', style: NavTypography.accentTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 80,
        style: NavTypography.bodyMedium,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Trip name',
          labelStyle: NavTypography.caption,
          counterText: '',
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('SAVE'),
        ),
      ],
    );
  }
}

class _EmptyStops extends StatelessWidget {
  const _EmptyStops({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.add_road, size: 44, color: NavColors.sepiaInkFaint),
        const SizedBox(height: 8),
        const Text('Where are you riding?', style: NavTypography.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        const Text(
          'Add towns, landmarks or addresses as stops, then build a turn-by-turn route.',
          style: NavTypography.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        NavButton(
          label: 'Add first stop',
          icon: Icons.add_location_alt_outlined,
          onPressed: onAdd,
        ),
      ],
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({required this.index, required this.place, required this.onRemove});

  final int index;
  final TripPlace place;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
        decoration: BoxDecoration(
          color: NavColors.parchment,
          border: Border.all(color: NavColors.inkLineStrong, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: NavColors.sepiaInk, shape: BoxShape.circle),
              child: Text(
                '${index + 1}',
                style: NavTypography.labelMedium.copyWith(color: NavColors.parchmentLight),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: NavTypography.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (place.address != null)
                    Text(
                      place.address!,
                      style: NavTypography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove stop',
              onPressed: onRemove,
              icon: const Icon(Icons.close, color: NavColors.sepiaInkSoft, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: NavColors.parchment,
        border: Border.all(color: NavColors.inkLineStrong, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Text(value, style: NavTypography.displaySmall),
          const SizedBox(height: 2),
          Text(label.toUpperCase(), style: NavTypography.caption),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.index, required this.step});

  final int index;
  final RouteStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '${index + 1}.',
              style: NavTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: NavColors.sepiaInkSoft,
              ),
            ),
          ),
          Expanded(
            child: Text(
              step.instruction,
              style: NavTypography.bodySmall.copyWith(color: NavColors.sepiaInk),
            ),
          ),
          const SizedBox(width: 8),
          Text(formatDistance(step.distanceMeters), style: NavTypography.caption),
        ],
      ),
    );
  }
}
