class TripPlace {
  const TripPlace({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.address,
  });

  final String name;
  final double latitude;
  final double longitude;
  final String? address;

  factory TripPlace.fromJson(Map<String, dynamic> json) {
    return TripPlace(
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        if (address != null) 'address': address,
      };

  @override
  bool operator ==(Object other) =>
      other is TripPlace &&
      other.name == name &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.address == address;

  @override
  int get hashCode => Object.hash(name, latitude, longitude, address);
}
