import 'package:drift/native.dart';
import 'package:feature_map/feature_map.dart';
import 'package:feature_map/src/data/app_database.dart';
import 'package:feature_map/src/data/trips_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NavigatorDatabase db;
  late TripsRepository repository;

  setUp(() {
    db = NavigatorDatabase.forTesting(NativeDatabase.memory());
    repository = TripsRepository(db);
  });

  tearDown(() => db.close());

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

  const places = [
    TripPlace(name: 'Munnar', latitude: 10.0, longitude: 77.0),
    TripPlace(name: 'Kochi', latitude: 10.1, longitude: 77.1),
  ];

  test('saves, lists newest first and deletes trips', () async {
    expect(await repository.allTrips(), isEmpty);

    final first = await repository.saveTrip(
      name: '  Munnar to Kochi ',
      places: places,
      route: route,
    );
    final second = await repository.saveTrip(
      name: 'Coast run',
      places: places,
      route: route,
    );

    expect(first.id, isNot(second.id));
    expect(first.name, 'Munnar to Kochi');
    expect(first.places, places);
    expect(first.route.points, hasLength(2));
    expect(first.route.steps.single.instruction, 'Head north on MG Road');

    final trips = await repository.allTrips();
    expect(trips.map((t) => t.name).toList(), ['Coast run', 'Munnar to Kochi']);

    await repository.deleteTrip(first.id);
    final remaining = await repository.allTrips();
    expect(remaining.map((t) => t.name).toList(), ['Coast run']);
  });
}
