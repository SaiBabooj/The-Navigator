import 'package:feature_map/feature_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatDistance switches units at 1 km and 10 km', () {
    expect(formatDistance(420), '420 m');
    expect(formatDistance(999.6), '1000 m');
    expect(formatDistance(1500), '1.5 km');
    expect(formatDistance(9999), '10.0 km');
    expect(formatDistance(12345), '12 km');
  });

  test('formatDuration renders minutes and hours', () {
    expect(formatDuration(90), '1 min');
    expect(formatDuration(3540), '59 min');
    expect(formatDuration(3600), '1h');
    expect(formatDuration(5400), '1h 30m');
  });

  test('formatBytes renders sized units', () {
    expect(formatBytes(512), '512 B');
    expect(formatBytes(2048), '2 KB');
    expect(formatBytes(3 * 1024 * 1024), '3.0 MB');
    expect(formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
  });

  test('TripPlace JSON round-trips', () {
    const place = TripPlace(
      name: 'Munnar',
      latitude: 10.0889,
      longitude: 77.0595,
      address: 'Munnar, Kerala',
    );
    expect(TripPlace.fromJson(place.toJson()), place);

    const bare = TripPlace(name: 'Nowhere', latitude: 1, longitude: 2);
    expect(bare.toJson().containsKey('address'), isFalse);
    expect(TripPlace.fromJson(bare.toJson()), bare);
  });

  test('TripRoute JSON round-trips with steps and points', () {
    const route = TripRoute(
      distanceMeters: 12345.6,
      durationSeconds: 900.0,
      points: [TripPoint(10.0, 77.0), TripPoint(10.1, 77.1)],
      steps: [
        RouteStep(
          instruction: 'Head north on MG Road',
          distanceMeters: 500.0,
          durationSeconds: 60.0,
        ),
      ],
    );
    final restored = TripRoute.fromJson(route.toJson());
    expect(restored.distanceMeters, route.distanceMeters);
    expect(restored.durationSeconds, route.durationSeconds);
    expect(restored.points.first.latitude, 10.0);
    expect(restored.points.last.longitude, 77.1);
    expect(restored.steps.single.instruction, 'Head north on MG Road');
    expect(restored.distanceKm, closeTo(12.3456, 1e-9));
    expect(restored.duration, const Duration(seconds: 900));
  });
}
