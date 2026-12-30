import 'dart:async';

import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import 'format.dart';
import 'providers/map_providers.dart';
import 'providers/trip_planner_provider.dart';
import 'widgets/nav_snack.dart';
import 'widgets/offline_maps_sheet.dart';
import 'widgets/parchment_sheet.dart';
import 'widgets/plan_trip_sheet.dart';
import 'widgets/place_search_view.dart';
import 'widgets/saved_trips_sheet.dart';

/// Map module entry point: full-bleed parchment map with parchment overlays
/// for place search, trip planning, saved trips and offline regions.
class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key});

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  void _onMapCreated(MapLibreMapController controller) {
    ref.read(mapViewControllerProvider).attach(controller);
  }

  void _onStyleLoaded() {
    unawaited(ref.read(mapViewControllerProvider).onStyleLoaded());
  }

  @override
  Widget build(BuildContext context) {
    final mapBuilder = ref.watch(mapCanvasBuilderProvider);
    final planner = ref.watch(tripPlannerProvider);

    return Scaffold(
      backgroundColor: NavColors.parchment,
      body: Stack(
        fit: StackFit.expand,
        children: [
          mapBuilder(
            context,
            onMapCreated: _onMapCreated,
            onStyleLoaded: _onStyleLoaded,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Align(alignment: Alignment.centerLeft, child: _BrandChip()),
                    const SizedBox(height: 8),
                    _SearchBarButton(onTap: _openPlaceSearch),
                    if (planner.places.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _TripStatusPill(planner: planner, onTap: _openPlanTrip),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: _MapDock(
                  onPlanTrip: _openPlanTrip,
                  onSavedTrips: _openSavedTrips,
                  onOfflineMaps: _openOfflineMaps,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPlaceSearch() async {
    await showParchmentSheet<void>(
      context: context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ParchmentSheetHeader(
            title: 'Find a place',
            caption: 'Add it as a stop on your trip',
          ),
          Expanded(
            child: PlaceSearchView(
              onSelected: (place) {
                ref.read(tripPlannerProvider.notifier).addPlace(place);
                showNavSnack(sheetContext, 'Added ${place.name} to your trip');
                Navigator.of(sheetContext).pop();
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPlanTrip() async {
    await showParchmentSheet<void>(
      context: context,
      builder: (_) => const PlanTripSheet(),
    );
  }

  Future<void> _openSavedTrips() async {
    await showParchmentSheet<void>(
      context: context,
      builder: (_) => const SavedTripsSheet(),
    );
  }

  Future<void> _openOfflineMaps() async {
    await showParchmentSheet<void>(
      context: context,
      builder: (_) => const OfflineMapsSheet(),
    );
  }
}

class _BrandChip extends StatelessWidget {
  const _BrandChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
      decoration: BoxDecoration(
        color: NavColors.parchmentLight.withValues(alpha: 0.94),
        border: Border.all(color: NavColors.sepiaInk, width: 1.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CompassMark(size: 20),
          SizedBox(width: 6),
          Text('THE NAVIGATOR', style: NavTypography.accentLabel),
        ],
      ),
    );
  }
}

class _SearchBarButton extends StatelessWidget {
  const _SearchBarButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NavColors.parchmentLight.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: NavColors.sepiaInk, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: const Color(0x554A3620),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.search, color: NavColors.sepiaInkSoft),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Search places, towns, landmarks',
                  style: NavTypography.bodyMedium.copyWith(color: NavColors.sepiaInkFaint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripStatusPill extends StatelessWidget {
  const _TripStatusPill({required this.planner, required this.onTap});

  final TripPlannerState planner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final route = planner.route;
    final String title;
    final String caption;
    if (route != null && planner.status == TripPlanStatus.ready) {
      title = '${formatDistance(route.distanceMeters)} · ${formatDuration(route.durationSeconds)}';
      caption = 'Route ready — tap for turn-by-turn';
    } else if (planner.status == TripPlanStatus.routing) {
      title = 'Charting your route…';
      caption = 'Hold steady';
    } else {
      final count = planner.places.length;
      title = '$count stop${count == 1 ? '' : 's'} planned';
      caption = count >= 2 ? 'Tap to build the route' : 'Tap to add another stop';
    }

    return Material(
      color: NavColors.parchmentLight.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: NavColors.sepiaInk, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: const Color(0x554A3620),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.route, color: NavColors.rust),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: NavTypography.labelLarge),
                    Text(caption, style: NavTypography.caption),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: NavColors.sepiaInkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapDock extends StatelessWidget {
  const _MapDock({
    required this.onPlanTrip,
    required this.onSavedTrips,
    required this.onOfflineMaps,
  });

  final VoidCallback onPlanTrip;
  final VoidCallback onSavedTrips;
  final VoidCallback onOfflineMaps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DockButton(
            icon: Icons.alt_route,
            label: 'Plan',
            onTap: onPlanTrip,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DockButton(
            icon: Icons.bookmarks_outlined,
            label: 'Saved',
            onTap: onSavedTrips,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DockButton(
            icon: Icons.download_for_offline_outlined,
            label: 'Offline',
            onTap: onOfflineMaps,
          ),
        ),
      ],
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NavColors.parchmentLight.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: NavColors.sepiaInk, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: const Color(0x554A3620),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: NavColors.sepiaInk, size: 24),
              const SizedBox(height: 4),
              Text(
                label.toUpperCase(),
                style: NavTypography.caption.copyWith(
                  color: NavColors.sepiaInk,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
