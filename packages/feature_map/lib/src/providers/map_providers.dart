import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../data/trips_repository.dart';
import '../map_style.dart';
import '../services/geocoding_service.dart';
import '../services/routing_service.dart';
import 'map_view_controller.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final geocodingServiceProvider = Provider<GeocodingService>(
  (ref) => GeocodingService(ref.watch(httpClientProvider)),
);

final routingServiceProvider = Provider<RoutingService>(
  (ref) => RoutingService(ref.watch(httpClientProvider)),
);

final databaseProvider = Provider<NavigatorDatabase>((ref) {
  final db = NavigatorDatabase();
  ref.onDispose(db.close);
  return db;
});

final tripsRepositoryProvider = Provider<TripsRepository>(
  (ref) => TripsRepository(ref.watch(databaseProvider)),
);

final mapViewControllerProvider = Provider<MapViewController>((ref) {
  final controller = MapViewController();
  ref.onDispose(controller.detach);
  return controller;
});

typedef MapCanvasBuilder = Widget Function(
  BuildContext context, {
  required ValueChanged<MapLibreMapController> onMapCreated,
  required VoidCallback onStyleLoaded,
});

/// Builds the map canvas. Overridden in widget tests with a plain placeholder
/// because the native platform view cannot be created in the test harness.
final mapCanvasBuilderProvider = Provider<MapCanvasBuilder>((ref) {
  return (context, {required onMapCreated, required onStyleLoaded}) {
    return MapLibreMap(
      styleString: kParchmentStyleAsset,
      initialCameraPosition: const CameraPosition(
        target: LatLng(20.5937, 78.9629),
        zoom: 4.2,
      ),
      onMapCreated: onMapCreated,
      onStyleLoadedCallback: onStyleLoaded,
      attributionEnabled: true,
    );
  };
});
