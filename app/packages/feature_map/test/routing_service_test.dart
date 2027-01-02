import 'dart:convert';

import 'package:feature_map/feature_map.dart';
import 'package:feature_map/src/services/routing_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _osrmResponse({
  String code = 'Ok',
  List<Map<String, dynamic>>? routes,
}) {
  return http.Response(
    jsonEncode({
      'code': code,
      'routes': routes ??
          [
            {
              'distance': 12345.6,
              'duration': 900.0,
              'geometry': {
                'type': 'LineString',
                'coordinates': [
                  [77.0, 10.0],
                  [77.05, 10.05],
                  [77.1, 10.1],
                ],
              },
              'legs': [
                {
                  'steps': [
                    {
                      'name': 'MG Road',
                      'distance': 500.0,
                      'duration': 60.0,
                      'maneuver': {'type': 'depart', 'modifier': 'north'},
                    },
                    {
                      'name': 'NH 544',
                      'distance': 5000.0,
                      'duration': 400.0,
                      'maneuver': {'type': 'turn', 'modifier': 'right'},
                    },
                    {
                      'name': 'Ring Road',
                      'distance': 800.0,
                      'duration': 50.0,
                      'maneuver': {
                        'type': 'roundabout',
                        'modifier': 'right',
                        'exit': 3,
                      },
                    },
                    {
                      'name': '',
                      'distance': 0.0,
                      'duration': 0.0,
                      'maneuver': {'type': 'arrive'},
                    },
                  ],
                },
              ],
            },
          ],
    }),
    200,
  );
}

const _stops = [
  TripPlace(name: 'Munnar', latitude: 10.0, longitude: 77.0),
  TripPlace(name: 'Kochi', latitude: 10.1, longitude: 77.1),
];

void main() {
  group('RoutingService', () {
    test('parses geometry, totals and turn instructions from OSRM', () async {
      late Uri requested;
      final client = MockClient((request) async {
        requested = request.url;
        return _osrmResponse();
      });

      final route = await RoutingService(client).buildRoute(_stops);

      expect(requested.host, 'router.project-osrm.org');
      expect(
        requested.path,
        '/route/v1/driving/77.0,10.0;77.1,10.1',
      );
      expect(requested.queryParameters['overview'], 'full');
      expect(requested.queryParameters['geometries'], 'geojson');
      expect(requested.queryParameters['steps'], 'true');

      expect(route.distanceMeters, 12345.6);
      expect(route.durationSeconds, 900.0);
      expect(route.points, hasLength(3));
      // GeoJSON is [lng, lat]; TripPoint is (lat, lng).
      expect(route.points.first.latitude, 10.0);
      expect(route.points.first.longitude, 77.0);
      expect(route.points.last.latitude, 10.1);
      expect(route.points.last.longitude, 77.1);
      expect(
        route.steps.map((s) => s.instruction).toList(),
        [
          'Head north on MG Road',
          'Turn right onto NH 544',
          'Take the roundabout, exit 3 onto Ring Road',
          'Arrive at destination',
        ],
      );
    });

    test('requires at least two stops', () async {
      final client = MockClient((_) async => fail('should not be called'));
      expect(
        () => RoutingService(client).buildRoute(const [
          TripPlace(name: 'Solo', latitude: 10.0, longitude: 77.0),
        ]),
        throwsA(isA<RoutingException>()),
      );
    });

    test('throws when OSRM reports no route', () async {
      final client = MockClient((_) async => _osrmResponse(code: 'NoRoute'));
      expect(
        () => RoutingService(client).buildRoute(_stops),
        throwsA(
          isA<RoutingException>().having(
            (e) => e.message,
            'message',
            'No route found (NoRoute)',
          ),
        ),
      );
    });

    test('throws on a non-200 response', () async {
      final client = MockClient((_) async => http.Response('boom', 500));
      expect(
        () => RoutingService(client).buildRoute(_stops),
        throwsA(isA<RoutingException>()),
      );
    });
  });
}
