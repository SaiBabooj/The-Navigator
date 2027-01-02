import 'dart:convert';

import 'package:feature_map/src/services/geocoding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('GeocodingService', () {
    test('parses Nominatim results into places', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode([
            {
              'name': 'Munnar',
              'display_name': 'Munnar, Idukki, Kerala, India',
              'lat': '10.0889',
              'lon': '77.0595',
            },
            {
              'display_name': 'Munnar Tea Museum, Nallathanni, Kerala, India',
              'lat': '10.09',
              'lon': '77.06',
            },
          ]),
          200,
        );
      });

      final places = await GeocodingService(client).search('  Munnar ');

      expect(captured.url.host, 'nominatim.openstreetmap.org');
      expect(captured.url.path, '/search');
      expect(captured.url.queryParameters['q'], 'Munnar');
      expect(captured.url.queryParameters['format'], 'jsonv2');
      expect(captured.url.queryParameters['limit'], '6');
      expect(captured.headers['User-Agent'], contains('TheNavigatorApp'));

      expect(places, hasLength(2));
      expect(places.first.name, 'Munnar');
      expect(places.first.address, 'Munnar, Idukki, Kerala, India');
      expect(places.first.latitude, closeTo(10.0889, 1e-9));
      expect(places.first.longitude, closeTo(77.0595, 1e-9));
      // Falls back to the first part of display_name when name is missing.
      expect(places.last.name, 'Munnar Tea Museum');
    });

    test('skips the network for very short queries', () async {
      final client = MockClient((_) async => fail('should not be called'));
      final places = await GeocodingService(client).search(' M ');
      expect(places, isEmpty);
    });

    test('throws on a non-200 response', () async {
      final client = MockClient((_) async => http.Response('nope', 429));
      expect(
        () => GeocodingService(client).search('Munnar'),
        throwsA(
          isA<GeocodingException>().having(
            (e) => e.message,
            'message',
            contains('429'),
          ),
        ),
      );
    });
  });
}
