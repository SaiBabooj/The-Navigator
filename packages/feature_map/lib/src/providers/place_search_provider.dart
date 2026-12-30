import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/trip_place.dart';
import '../services/geocoding_service.dart';
import 'map_providers.dart';

class PlaceSearchState {
  const PlaceSearchState({
    this.query = '',
    this.loading = false,
    this.results = const [],
    this.error,
  });

  final String query;
  final bool loading;
  final List<TripPlace> results;
  final String? error;
}

class PlaceSearchController extends StateNotifier<PlaceSearchState> {
  PlaceSearchController(this._service) : super(const PlaceSearchState());

  final GeocodingService _service;
  Timer? _debounce;
  int _requestId = 0;

  void search(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      _requestId++;
      state = PlaceSearchState(query: query);
      return;
    }
    state = PlaceSearchState(
      query: query,
      loading: true,
      results: state.results,
    );
    final id = ++_requestId;
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => _run(trimmed, id),
    );
  }

  Future<void> _run(String query, int id) async {
    try {
      final results = await _service.search(query);
      if (!mounted || id != _requestId) return;
      state = PlaceSearchState(query: state.query, results: results);
    } on GeocodingException catch (e) {
      if (!mounted || id != _requestId) return;
      state = PlaceSearchState(query: state.query, error: e.message);
    } catch (_) {
      if (!mounted || id != _requestId) return;
      state = PlaceSearchState(
        query: state.query,
        error: 'Search unavailable — check your connection',
      );
    }
  }

  void clear() {
    _debounce?.cancel();
    _requestId++;
    state = const PlaceSearchState();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

final placeSearchProvider = StateNotifierProvider.autoDispose<
    PlaceSearchController, PlaceSearchState>(
  (ref) => PlaceSearchController(ref.watch(geocodingServiceProvider)),
);
