import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/trip_place.dart';

class GeocodingException implements Exception {
  const GeocodingException(this.message);

  final String message;

  @override
  String toString() => 'GeocodingException: $message';
}

/// Place search backed by the public OpenStreetMap Nominatim API.
class GeocodingService {
  GeocodingService(this._client);

  final http.Client _client;

  Future<List<TripPlace>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': trimmed,
      'format': 'jsonv2',
      'limit': '6',
      'addressdetails': '1',
      'accept-language': 'en',
    });

    final response = await _client.get(
      uri,
      headers: const {'User-Agent': 'TheNavigatorApp/0.1 (biker companion app)'},
    );
    if (response.statusCode != 200) {
      throw GeocodingException('Search failed (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      final displayName = map['display_name'] as String? ?? '';
      final name = (map['name'] as String?)?.trim();
      return TripPlace(
        name: (name == null || name.isEmpty) ? displayName.split(',').first : name,
        address: displayName,
        latitude: double.parse(map['lat'] as String),
        longitude: double.parse(map['lon'] as String),
      );
    }).toList(growable: false);
  }
}
