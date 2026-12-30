import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/saved_trip.dart';
import '../models/trip_place.dart';
import '../models/trip_route.dart';
import '../services/routing_service.dart';
import 'map_providers.dart';
import 'map_view_controller.dart';

enum TripPlanStatus { idle, routing, ready, error }

class TripPlannerState {
  const TripPlannerState({
    this.name = '',
    this.places = const [],
    this.route,
    this.status = TripPlanStatus.idle,
    this.error,
  });

  final String name;
  final List<TripPlace> places;
  final TripRoute? route;
  final TripPlanStatus status;
  final String? error;

  bool get canBuildRoute =>
      places.length >= 2 && status != TripPlanStatus.routing;

  String get suggestedName {
    if (places.isEmpty) return 'New trip';
    if (places.length == 1) return 'Trip to ${places.first.name}';
    return '${places.first.name} to ${places.last.name}';
  }
}

class TripPlannerController extends StateNotifier<TripPlannerState> {
  TripPlannerController(this._ref) : super(const TripPlannerState());

  final Ref _ref;

  MapViewController get _map => _ref.read(mapViewControllerProvider);

  void setName(String name) {
    state = TripPlannerState(
      name: name,
      places: state.places,
      route: state.route,
      status: state.status,
      error: state.error,
    );
  }

  void addPlace(TripPlace place) {
    if (state.places.contains(place)) return;
    final places = [...state.places, place];
    state = TripPlannerState(name: state.name, places: places);
    unawaited(_map.showPlaces(places));
    unawaited(_map.showRoute(null));
    unawaited(_map.focusPlace(place));
  }

  void removePlaceAt(int index) {
    if (index < 0 || index >= state.places.length) return;
    final places = [...state.places]..removeAt(index);
    state = TripPlannerState(name: state.name, places: places);
    unawaited(_map.showPlaces(places));
    unawaited(_map.showRoute(null));
  }

  Future<void> buildRoute() async {
    if (!state.canBuildRoute) return;
    state = TripPlannerState(
      name: state.name,
      places: state.places,
      status: TripPlanStatus.routing,
    );
    try {
      final route = await _ref.read(routingServiceProvider).buildRoute(state.places);
      if (!mounted) return;
      state = TripPlannerState(
        name: state.name,
        places: state.places,
        route: route,
        status: TripPlanStatus.ready,
      );
      unawaited(_map.showPlaces(state.places));
      unawaited(_map.showRoute(route));
      unawaited(_map.fitRoute(route));
    } on RoutingException catch (e) {
      if (!mounted) return;
      state = TripPlannerState(
        name: state.name,
        places: state.places,
        status: TripPlanStatus.error,
        error: e.message,
      );
    } catch (_) {
      if (!mounted) return;
      state = TripPlannerState(
        name: state.name,
        places: state.places,
        status: TripPlanStatus.error,
        error: 'Could not build a route — check your connection',
      );
    }
  }

  Future<SavedTrip> saveTrip(String name) async {
    final route = state.route;
    if (route == null) {
      throw StateError('Build the route before saving');
    }
    final trimmed = name.trim();
    final saved = await _ref
        .read(tripsRepositoryProvider)
        .saveTrip(name: trimmed, places: state.places, route: route);
    state = TripPlannerState(
      name: trimmed,
      places: state.places,
      route: route,
      status: TripPlanStatus.ready,
    );
    _ref.invalidate(savedTripsProvider);
    return saved;
  }

  void loadTrip(SavedTrip trip) {
    state = TripPlannerState(
      name: trip.name,
      places: trip.places,
      route: trip.route,
      status: TripPlanStatus.ready,
    );
    unawaited(_map.showPlaces(trip.places));
    unawaited(_map.showRoute(trip.route));
    unawaited(_map.fitRoute(trip.route));
  }

  void clear() {
    state = const TripPlannerState();
    unawaited(_map.showPlaces(const []));
    unawaited(_map.showRoute(null));
  }
}

final tripPlannerProvider =
    StateNotifierProvider<TripPlannerController, TripPlannerState>(
  TripPlannerController.new,
);

final savedTripsProvider = FutureProvider.autoDispose<List<SavedTrip>>(
  (ref) => ref.watch(tripsRepositoryProvider).allTrips(),
);
