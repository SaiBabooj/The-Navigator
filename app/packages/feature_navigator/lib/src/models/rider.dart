/// Last known position shared by one rider.
class RiderLocation {
  const RiderLocation({
    required this.latitude,
    required this.longitude,
    this.heading,
    this.speed,
    this.accuracy,
    required this.updatedAt,
  });

  final double latitude;
  final double longitude;
  final double? heading;
  final double? speed;
  final double? accuracy;
  final DateTime updatedAt;

  factory RiderLocation.fromRow(Map<String, dynamic> row) {
    return RiderLocation(
      latitude: (row['lat'] as num).toDouble(),
      longitude: (row['lng'] as num).toDouble(),
      heading: (row['heading'] as num?)?.toDouble(),
      speed: (row['speed'] as num?)?.toDouble(),
      accuracy: (row['accuracy'] as num?)?.toDouble(),
      updatedAt:
          DateTime.tryParse((row['updated_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}

/// One member of a ride room and, once they have GPS, their position.
class Rider {
  const Rider({
    required this.userId,
    required this.displayName,
    required this.role,
    this.location,
  });

  final String userId;
  final String displayName;

  /// `host` or `rider`.
  final String role;
  final RiderLocation? location;

  bool get isHost => role == 'host';

  Rider withLocation(RiderLocation? location) {
    return Rider(
      userId: userId,
      displayName: displayName,
      role: role,
      location: location,
    );
  }
}
