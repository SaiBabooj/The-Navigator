import 'trip_place.dart';
import 'trip_route.dart';

class SavedTrip {
  const SavedTrip({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.places,
    required this.route,
  });

  final int id;
  final String name;
  final DateTime createdAt;
  final List<TripPlace> places;
  final TripRoute route;
}
