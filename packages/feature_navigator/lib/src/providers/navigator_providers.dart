import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/location_tracker.dart';
import '../services/ride_room_service.dart';
import '../services/supabase_ride_room_service.dart';

/// Reuses the parchment style bundled with `feature_map` (shipped in the same app).
const String kRoomMapStyleAsset =
    'packages/feature_map/assets/map/parchment_style.json';

/// Backend client for ride rooms. Created lazily so tests that never open a
/// room don't need Supabase.initialize().
final rideRoomServiceProvider = Provider<RideRoomService>((ref) {
  return SupabaseRideRoomService(Supabase.instance.client);
});

final locationTrackerProvider = Provider<LocationTracker>((ref) {
  return const GeolocatorLocationTracker();
});

typedef RoomCanvasBuilder = Widget Function(
  BuildContext context, {
  required ValueChanged<MapLibreMapController> onMapCreated,
  required VoidCallback onStyleLoaded,
});

typedef RoomQrBuilder = Widget Function(
  BuildContext context, {
  required String code,
  String? roomName,
});

/// Builds the join-QR card shown from the host HUD. The app overrides this
/// with feature_qrspace's `RoomQrCard`; null hides the QR action.
final roomQrBuilderProvider = Provider<RoomQrBuilder?>((ref) => null);

/// Builds the room HUD map canvas. Overridden in widget tests with a plain
/// placeholder because the native platform view cannot be created in the
/// test harness.
final roomCanvasBuilderProvider = Provider<RoomCanvasBuilder>((ref) {
  return (context, {required onMapCreated, required onStyleLoaded}) {
    return MapLibreMap(
      styleString: kRoomMapStyleAsset,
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
