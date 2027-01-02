import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/trip_place.dart';
import '../models/trip_route.dart';

class RoutingException implements Exception {
  const RoutingException(this.message);

  final String message;

  @override
  String toString() => 'RoutingException: $message';
}

/// Route computation backed by the public OSRM demo server.
/// Returns geometry plus precomputed turn instructions.
class RoutingService {
  RoutingService(this._client);

  final http.Client _client;

  Future<TripRoute> buildRoute(List<TripPlace> places) async {
    if (places.length < 2) {
      throw const RoutingException('At least two stops are needed');
    }

    final coords = places
        .map((p) => '${p.longitude},${p.latitude}')
        .join(';');
    final uri = Uri.https('router.project-osrm.org', '/route/v1/driving/$coords', {
      'overview': 'full',
      'geometries': 'geojson',
      'steps': 'true',
      'alternatives': 'false',
    });

    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw RoutingException('Routing failed (${response.statusCode})');
    }

    final body = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    if (body['code'] != 'Ok') {
      throw RoutingException('No route found (${body['code']})');
    }

    final routes = body['routes'] as List<dynamic>;
    if (routes.isEmpty) throw const RoutingException('No route found');

    final route = Map<String, dynamic>.from(routes.first as Map);
    final geometry = Map<String, dynamic>.from(route['geometry'] as Map);
    final points = (geometry['coordinates'] as List<dynamic>).map((c) {
      final pair = c as List<dynamic>;
      // GeoJSON is [longitude, latitude].
      return TripPoint((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
    }).toList(growable: false);

    final steps = <RouteStep>[];
    for (final leg in route['legs'] as List<dynamic>) {
      for (final step in (leg as Map)['steps'] as List<dynamic>) {
        final stepMap = Map<String, dynamic>.from(step as Map);
        steps.add(
          RouteStep(
            instruction: _describeStep(stepMap),
            distanceMeters: (stepMap['distance'] as num).toDouble(),
            durationSeconds: (stepMap['duration'] as num).toDouble(),
          ),
        );
      }
    }

    return TripRoute(
      distanceMeters: (route['distance'] as num).toDouble(),
      durationSeconds: (route['duration'] as num).toDouble(),
      points: points,
      steps: steps,
    );
  }

  static String _describeStep(Map<String, dynamic> step) {
    final maneuver = Map<String, dynamic>.from(step['maneuver'] as Map);
    final type = maneuver['type'] as String? ?? '';
    final modifier = (maneuver['modifier'] as String? ?? '').replaceAll('_', ' ');
    final roadName = (step['name'] as String? ?? '').trim();
    final onto = roadName.isEmpty ? '' : ' onto $roadName';

    switch (type) {
      case 'depart':
        final heading = modifier.isEmpty ? '' : ' $modifier';
        return 'Head$heading${roadName.isEmpty ? '' : ' on $roadName'}';
      case 'arrive':
        return 'Arrive at destination';
      case 'turn':
        return 'Turn $modifier$onto';
      case 'new name':
      case 'continue':
        return 'Continue $modifier$onto'.replaceAll('  ', ' ');
      case 'merge':
        return 'Merge $modifier$onto';
      case 'on ramp':
        return 'Take the ramp $modifier$onto';
      case 'off ramp':
        return 'Take the exit $modifier$onto';
      case 'fork':
        return 'Keep $modifier at the fork$onto';
      case 'end of road':
        return 'Turn $modifier at the end of the road$onto';
      case 'roundabout':
      case 'rotary':
        final exit = maneuver['exit'];
        final exitText = exit == null ? '' : ', exit $exit';
        return 'Take the roundabout$exitText$onto';
      case 'exit roundabout':
      case 'exit rotary':
        return 'Leave the roundabout$onto';
      default:
        if (type.isEmpty) return 'Continue$onto';
        final label = type[0].toUpperCase() + type.substring(1);
        return modifier.isEmpty ? '$label$onto' : '$label $modifier$onto';
    }
  }
}
