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
              : PressableIcon(
                  icon: Icons.delete_sweep_outlined,
                  tooltip: 'Clear trip',
                  color: NavColors.rust,
                  onPressed: () => ref.read(tripPlannerProvider.notifier).clear(),
                ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            children: [
              if (planner.places.isEmpty)
                _EmptyStops(onAdd: () => setState(() => _searching = true))
              else ...[
                for (var i = 0; i < planner.places.length; i++)
                  _StopTile(
                    index: i,
                    place: planner.places[i],
                    isLast: i == planner.places.length - 1,
                    onRemove: () => ref.read(tripPlannerProvider.notifier).removePlaceAt(i),
                  ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _searching = true),
                    style: TextButton.styleFrom(
                      foregroundColor: NavColors.sepiaInk,
                      backgroundColor: NavColors.sepiaInk.withValues(alpha: 0.07),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: NavColors.inkLineStrong, width: 1),
                      ),
                    ),
                    icon: const Icon(Icons.add_location_alt_outlined, color: NavColors.sepiaInk, size: 20),
                    label: const Text('ADD STOP', style: NavTypography.labelMedium),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ..._buildRouteSection(context, planner),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRouteSection(BuildContext context, TripPlannerState planner) {
    if (planner.status == TripPlanStatus.routing) {
      return [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: NavColors.parchment.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: NavColors.inkLineStrong, width: 1),
          ),
          child: const Row(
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
            Expanded(
              child: _Stat(
                icon: Icons.route,
                label: 'Distance',
                value: formatDistance(route.distanceMeters),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Stat(
                icon: Icons.schedule,
                label: 'Ride time',
                value: formatDuration(route.durationSeconds),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        NavButton(
          label: 'Save trip',
          icon: Icons.bookmark_add_outlined,
          onPressed: () => unawaited(_saveTrip(context, planner)),
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Turn by turn', caption: 'Stored with the route for offline riding'),
        const SizedBox(height: 12),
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
            borderRadius: BorderRadius.circular(12),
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
        const SizedBox(height: 10),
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
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: NavColors.sepiaInk, width: 1.6),
      ),
      title: const Row(
        children: [
          Icon(Icons.bookmark_add_outlined, color: NavColors.rust, size: 22),
          SizedBox(width: 8),
          Text('Save trip', style: NavTypography.accentTitle),
        ],
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 80,
        style: NavTypography.bodyMedium,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Trip name',
          labelStyle: NavTypography.caption,
          counterText: '',
          filled: true,
          fillColor: NavColors.parchment,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: NavColors.inkLineStrong, width: 1.3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: NavColors.sepiaInk, width: 1.8),
          ),
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCEL'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          style: FilledButton.styleFrom(
            backgroundColor: NavColors.sepiaInk,
            foregroundColor: NavColors.parchmentLight,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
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
    return FadeSlideIn(
      child: OrnamentalFrame(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        child: Column(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: NavColors.sepiaInk.withValues(alpha: 0.07),
                border: Border.all(color: NavColors.inkLineStrong, width: 1),
              ),
              child: const Icon(Icons.add_road, size: 36, color: NavColors.sepiaInkSoft),
            ),
            const SizedBox(height: 12),
            const Text(
              'Where are you riding?',
              style: NavTypography.accentTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Add towns, landmarks or addresses as stops, then build a turn-by-turn route.',
              style: NavTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            NavButton(
              label: 'Add first stop',
              icon: Icons.add_location_alt_outlined,
              onPressed: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    required this.index,
    required this.place,
    required this.isLast,
    required this.onRemove,
  });

  final int index;
  final TripPlace place;
  final bool isLast;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: NavMotion.medium,
                  width: index == 0 ? 30 : 26,
                  height: index == 0 ? 30 : 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index == 0 ? NavColors.rust : NavColors.sepiaInk,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(color: Color(0x334A3620), offset: Offset(0, 2), blurRadius: 4),
                    ],
                  ),
                  child: Text(
                    '${index + 1}',
                    style: NavTypography.labelMedium.copyWith(
                      color: NavColors.parchmentLight,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: NavColors.sepiaInkSoft.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 12 : 8),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                decoration: BoxDecoration(
                  color: NavColors.parchment.withValues(alpha: 0.72),
                  border: Border.all(color: NavColors.inkLineStrong, width: 1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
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
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, color: NavColors.sepiaInkSoft, size: 20),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NavColors.parchmentLight, NavColors.parchment],
        ),
        border: Border.all(color: NavColors.inkLineStrong, width: 1.2),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Color(0x1F4A3620), offset: Offset(0, 2), blurRadius: 6, spreadRadius: -2),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: NavColors.rust.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 20, color: NavColors.rust),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: NavTypography.displaySmall),
                ),
                Text(label.toUpperCase(), style: NavTypography.caption),
              ],
            ),
          ),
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: NavColors.sepiaInk.withValues(alpha: 0.08),
              border: Border.all(color: NavColors.inkLineStrong, width: 1),
            ),
            child: Text(
              '${index + 1}',
              style: NavTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: NavColors.sepiaInk,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                step.instruction,
                style: NavTypography.bodySmall.copyWith(color: NavColors.sepiaInk),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: NavColors.inkLine,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                formatDistance(step.distanceMeters),
                style: NavTypography.caption.copyWith(color: NavColors.sepiaInkSoft),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
