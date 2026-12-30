import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/saved_trip.dart';
import '../models/trip_place.dart';
import '../models/trip_route.dart';
import 'app_database.dart';

class TripsRepository {
  TripsRepository(this._db);

  final NavigatorDatabase _db;

  Future<List<SavedTrip>> allTrips() async {
    final rows = await (_db.select(_db.trips)
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<SavedTrip> saveTrip({
    required String name,
    required List<TripPlace> places,
    required TripRoute route,
  }) async {
    final row = await _db.into(_db.trips).insertReturning(
          TripsCompanion.insert(
            name: name.trim(),
            createdAt: DateTime.now(),
            placesJson: jsonEncode(places.map((p) => p.toJson()).toList()),
            routeJson: jsonEncode(route.toJson()),
          ),
        );
    return _fromRow(row);
  }

  Future<void> deleteTrip(int id) async {
    await (_db.delete(_db.trips)..where((t) => t.id.equals(id))).go();
  }

  SavedTrip _fromRow(Trip row) {
    final places = (jsonDecode(row.placesJson) as List<dynamic>)
        .map((p) => TripPlace.fromJson(Map<String, dynamic>.from(p as Map)))
        .toList(growable: false);
    final route = TripRoute.fromJson(
      Map<String, dynamic>.from(jsonDecode(row.routeJson) as Map),
    );
    return SavedTrip(
      id: row.id,
      name: row.name,
      createdAt: row.createdAt,
      places: places,
      route: route,
    );
  }
}
