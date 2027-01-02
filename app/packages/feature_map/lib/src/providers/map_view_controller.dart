import 'package:maplibre_gl/maplibre_gl.dart';

import '../models/trip_place.dart';
import '../models/trip_route.dart';

/// Draws routes/waypoints on the MapLibre canvas and drives the camera.
/// Keeps pending state so calls made before the style loads are applied later.
class MapViewController {
  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  Line? _routeLine;
  List<Circle> _placeCircles = [];
  TripRoute? _route;
  List<TripPlace> _places = [];

  bool get isReady => _controller != null && _styleLoaded;

  void attach(MapLibreMapController controller) {
    _controller = controller;
    _styleLoaded = false;
  }

  void detach() {
    _controller = null;
    _styleLoaded = false;
    _routeLine = null;
    _placeCircles = [];
  }

  Future<void> onStyleLoaded() async {
    _styleLoaded = true;
    await _redraw();
  }

  Future<void> showRoute(TripRoute? route) async {
    _route = route;
    await _redraw();
  }

  Future<void> showPlaces(List<TripPlace> places) async {
    _places = List.of(places);
    await _redraw();
  }

  Future<void> focusPlace(TripPlace place) async {
    final controller = _controller;
    if (controller == null) return;
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(place.latitude, place.longitude), 13),
    );
  }

  Future<void> fitRoute(TripRoute route) async {
    final controller = _controller;
    if (controller == null || route.points.isEmpty) return;

    var minLat = route.points.first.latitude;
    var maxLat = minLat;
    var minLng = route.points.first.longitude;
    var maxLng = minLng;
    for (final p in route.points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    if ((maxLat - minLat) < 1e-6 && (maxLng - minLng) < 1e-6) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2),
          13,
        ),
      );
      return;
    }

    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        left: 56,
        top: 56,
        right: 56,
        bottom: 96,
      ),
    );
  }

  Future<LatLngBounds?> visibleBounds() async {
    final controller = _controller;
    if (controller == null) return null;
    try {
      return await controller.getVisibleRegion();
    } catch (_) {
      return null;
    }
  }

  Future<void> _redraw() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;

    final oldLine = _routeLine;
    if (oldLine != null) {
      _routeLine = null;
      try {
        await controller.removeLine(oldLine);
      } catch (_) {}
    }
    if (_placeCircles.isNotEmpty) {
      final old = List<Circle>.of(_placeCircles);
      _placeCircles = [];
      try {
        await controller.removeCircles(old);
      } catch (_) {}
    }

    final route = _route;
    if (route != null && route.points.length > 1) {
      try {
        _routeLine = await controller.addLine(
          LineOptions(
            geometry: route.points
                .map((p) => LatLng(p.latitude, p.longitude))
                .toList(growable: false),
            lineColor: '#A0452E',
            lineWidth: 5.0,
            lineOpacity: 0.9,
            lineJoin: 'round',
          ),
        );
      } catch (_) {}
    }

    if (_places.isNotEmpty) {
      try {
        _placeCircles = await controller.addCircles([
          for (final place in _places)
            CircleOptions(
              geometry: LatLng(place.latitude, place.longitude),
              circleColor: '#4A3620',
              circleRadius: 8.0,
              circleStrokeColor: '#F4E8C8',
              circleStrokeWidth: 3.0,
            ),
        ]);
      } catch (_) {}
    }
  }
}
