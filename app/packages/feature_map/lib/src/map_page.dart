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
  const MapPage({super.key, this.onBrandTap});

  /// Called when the "THE NAVIGATOR" brand chip is tapped; wired by the app
  /// shell to open the Start page.
  final VoidCallback? onBrandTap;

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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _BrandChip(onTap: widget.onBrandTap),
                        ),
                        const SizedBox(height: 10),
                        _SearchBarButton(onTap: _openPlaceSearch),
                        AnimatedSize(
                          duration: NavMotion.medium,
                          curve: NavMotion.enter,
                          alignment: Alignment.topCenter,
                          child: planner.places.isEmpty
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: FadeSlideIn(
                                    key: ValueKey(planner.places.first.name),
                                    rise: 0.02,
                                    child: _TripStatusPill(
                                      planner: planner,
                                      onTap: _openPlanTrip,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: _MapDock(
                      onPlanTrip: _openPlanTrip,
                      onSavedTrips: _openSavedTrips,
                      onOfflineMaps: _openOfflineMaps,
                    ),
                  ),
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
  const _BrandChip({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onTap != null,
      scale: 0.94,
      child: Tooltip(
        message: 'Open start page',
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [NavColors.parchmentLight, NavColors.parchment],
            ),
            border: Border.all(color: NavColors.sepiaInk, width: 1.2),
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(color: Color(0x334A3620), offset: Offset(0, 3), blurRadius: 8, spreadRadius: -3),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(7, 5, 10, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CompassMark(size: 22),
                      SizedBox(width: 7),
                      Text('THE NAVIGATOR', style: NavTypography.accentLabel),
                      SizedBox(width: 2),
                      Icon(Icons.expand_more, size: 18, color: NavColors.sepiaInkSoft),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBarButton extends StatelessWidget {
  const _SearchBarButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Material(
        color: NavColors.parchmentLight.withValues(alpha: 0.97),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: NavColors.sepiaInk, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        elevation: 3,
        shadowColor: const Color(0x664A3620),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NavColors.rust.withValues(alpha: 0.12),
                  ),
                  child: const Icon(Icons.search, color: NavColors.rust, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Search places, towns, landmarks',
                    style: NavTypography.bodyMedium.copyWith(color: NavColors.sepiaInkFaint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.travel_explore, color: NavColors.sepiaInkSoft, size: 20),
              ],
            ),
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
    final bool ready;
    if (route != null && planner.status == TripPlanStatus.ready) {
      title = '${formatDistance(route.distanceMeters)} · ${formatDuration(route.durationSeconds)}';
      caption = 'Route ready — tap for turn-by-turn';
      ready = true;
    } else if (planner.status == TripPlanStatus.routing) {
      title = 'Charting your route…';
      caption = 'Hold steady';
      ready = false;
    } else {
      final count = planner.places.length;
      title = '$count stop${count == 1 ? '' : 's'} planned';
      caption = count >= 2 ? 'Tap to build the route' : 'Tap to add another stop';
      ready = false;
    }

    return PressScale(
      child: Material(
        color: NavColors.parchmentLight.withValues(alpha: 0.97),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: NavColors.sepiaInk, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        elevation: 3,
        shadowColor: const Color(0x664A3620),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (ready ? NavColors.forest : NavColors.rust).withValues(alpha: 0.12),
                  ),
                  child: ready
                      ? const Icon(Icons.navigation_outlined, color: NavColors.forest, size: 19)
                      : planner.status == TripPlanStatus.routing
                          ? const Padding(
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: NavColors.rust,
                              ),
                            )
                          : const Icon(Icons.route, color: NavColors.rust, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: NavTypography.labelLarge),
                      Text(
                        caption,
                        style: NavTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: NavColors.sepiaInkSoft),
              ],
            ),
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
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: NavColors.sepiaInk, width: 1.4),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [NavColors.parchmentLight, NavColors.parchment],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x4D4A3620), offset: Offset(0, 6), blurRadius: 16, spreadRadius: -4),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _DockButton(
              icon: Icons.alt_route,
              label: 'Plan',
              onTap: onPlanTrip,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _DockButton(
              icon: Icons.bookmarks_outlined,
              label: 'Saved',
              onTap: onSavedTrips,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _DockButton(
              icon: Icons.download_for_offline_outlined,
              label: 'Offline',
              onTap: onOfflineMaps,
            ),
          ),
        ],
      ),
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
    return PressScale(
      scale: 0.95,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: NavColors.sepiaInk, size: 23),
                const SizedBox(height: 3),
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
      ),
    );
  }
}
