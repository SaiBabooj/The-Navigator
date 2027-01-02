import 'package:geolocator/geolocator.dart';

import 'ride_room_service.dart';

enum LocationAccess { granted, denied, deniedForever, serviceDisabled }

/// Device GPS access, wrapped so rooms can be tested without a real device.
abstract class LocationTracker {
  Future<LocationAccess> ensureAccess();

  Stream<LocationFix> positions();

  Future<void> openSettings();
}

class GeolocatorLocationTracker implements LocationTracker {
  const GeolocatorLocationTracker();

  @override
  Future<LocationAccess> ensureAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceDisabled;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        return LocationAccess.granted;
      }
      if (permission == LocationPermission.deniedForever) {
        return LocationAccess.deniedForever;
      }
      return LocationAccess.denied;
    } catch (_) {
      return LocationAccess.denied;
    }
  }

  @override
  Stream<LocationFix> positions() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 8,
      ),
    ).map(
      (position) => LocationFix(
        latitude: position.latitude,
        longitude: position.longitude,
        heading: position.heading >= 0 ? position.heading : null,
        speed: position.speed >= 0 ? position.speed : null,
        accuracy: position.accuracy,
      ),
    );
  }

  @override
  Future<void> openSettings() => Geolocator.openAppSettings();
}
