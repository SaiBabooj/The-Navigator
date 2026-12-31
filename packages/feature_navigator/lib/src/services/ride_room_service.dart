import '../models/ride_room.dart';
import '../models/rider.dart';

class RideRoomException implements Exception {
  const RideRoomException(this.message);

  final String message;

  @override
  String toString() => 'RideRoomException: $message';
}

/// A position fix ready to publish to the room.
class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    this.heading,
    this.speed,
    this.accuracy,
  });

  final double latitude;
  final double longitude;
  final double? heading;
  final double? speed;
  final double? accuracy;
}

/// Ride room backend contract (Supabase in production, fakes in tests).
abstract class RideRoomService {
  /// Returns the current rider id, signing in anonymously on first use.
  Future<String> ensureSignedIn();

  Future<RideRoom> createRoom({
    required String name,
    required String hostName,
  });

  Future<RideRoom> joinByCode({
    required String code,
    required String displayName,
  });

  /// Emits the live roster of the room (members merged with positions).
  Stream<List<Rider>> watchRiders(String roomId);

  /// Emits room updates; the host ending the ride flips [RideRoom.status].
  Stream<RideRoom> watchRoom(String roomId);

  Future<void> publishLocation({
    required String roomId,
    required LocationFix fix,
  });

  Future<void> leaveRoom(String roomId);

  Future<void> endRoom(String roomId);
}
