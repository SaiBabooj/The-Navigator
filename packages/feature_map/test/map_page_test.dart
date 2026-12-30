import 'dart:convert';

import 'package:core_ui/core_ui.dart';
import 'package:drift/native.dart';
import 'package:feature_map/feature_map.dart';
import 'package:feature_map/src/data/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:material_ui/material_ui.dart';

MapCanvasBuilder _fakeCanvas() {
  return (context, {required onMapCreated, required onStyleLoaded}) =>
      const ColoredBox(color: Color(0xFFF4E8C8));
}

class _FakeOfflineStore implements OfflineRegionStore {
  @override
  Future<List<OfflineRegionInfo>> listRegions() async => const [];

  @override
  Future<OfflineRegionStatusInfo> status(int id) async =>
      const OfflineRegionStatusInfo(complete: true, progress: 1, sizeBytes: 0);

  @override
  Future<void> resume(int id) async {}

  @override
  Future<OfflineRegionInfo> download({
    required String name,
    required ml.LatLngBounds bounds,
    required double minZoom,
    required double maxZoom,
    required void Function(OfflineRegionEvent event) onEvent,
  }) async {
    onEvent(const OfflineProgress(progress: 0.5, sizeBytes: 1024));
    onEvent(const OfflineSuccess());
    return OfflineRegionInfo(id: 1, name: name);
  }

  @override
  Future<void> delete(int id) async {}

  @override
  Future<void> clearAmbientCache() async {}
}

http.Client _fakeHttp() {
  return MockClient((request) async {
    if (request.url.host == 'nominatim.openstreetmap.org') {
      final q = (request.url.queryParameters['q'] ?? '').toLowerCase();
      final items = <Map<String, String>>[
        if (q.contains('munnar'))
          {
            'name': 'Munnar',
            'display_name': 'Munnar, Idukki, Kerala, India',
            'lat': '10.0889',
            'lon': '77.0595',
          },
        if (q.contains('kochi'))
          {
            'name': 'Kochi',
            'display_name': 'Kochi, Ernakulam, Kerala, India',
            'lat': '9.9312',
            'lon': '76.2673',
          },
      ];
      return http.Response(jsonEncode(items), 200);
    }
    if (request.url.host == 'router.project-osrm.org') {
      return http.Response(
        jsonEncode({
          'code': 'Ok',
          'routes': [
            {
              'distance': 12345.6,
              'duration': 900.0,
              'geometry': {
                'type': 'LineString',
                'coordinates': [
                  [77.0595, 10.0889],
                  [76.2673, 9.9312],
                ],
              },
              'legs': [
                {
                  'steps': [
                    {
                      'name': 'NH 85',
                      'distance': 12000.0,
                      'duration': 850.0,
                      'maneuver': {'type': 'depart', 'modifier': 'south'},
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
    return http.Response('not found', 404);
  });
}

Future<void> _pumpMap(WidgetTester tester) async {
  final db = NavigatorDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mapCanvasBuilderProvider.overrideWithValue(_fakeCanvas()),
        httpClientProvider.overrideWithValue(_fakeHttp()),
        databaseProvider.overrideWithValue(db),
        offlineRegionStoreProvider.overrideWithValue(_FakeOfflineStore()),
      ],
      child: MaterialApp(theme: NavTheme.light(), home: const MapPage()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _flushSnackBars(WidgetTester tester) async {
  await tester.pumpAndSettle(const Duration(seconds: 5));
}

void main() {
  testWidgets('plans, builds, saves and reloads a trip', (tester) async {
    await _pumpMap(tester);

    expect(find.text('Search places, towns, landmarks'), findsOneWidget);

    // First stop from the map search bar.
    await tester.tap(find.text('Search places, towns, landmarks'));
    await tester.pumpAndSettle();
    expect(find.text('FIND A PLACE'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Munnar');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Munnar'));
    await tester.pumpAndSettle();

    expect(find.text('Added Munnar to your trip'), findsOneWidget);
    expect(find.text('1 stop planned'), findsOneWidget);
    await _flushSnackBars(tester);

    // Open the planner: one stop is not enough to build a route yet.
    await tester.tap(find.text('PLAN'));
    await tester.pumpAndSettle();
    expect(find.text('PLAN TRIP'), findsOneWidget);
    expect(find.widgetWithText(NavButton, 'BUILD ROUTE'), findsOneWidget);
    expect(
      tester.widget<NavButton>(find.widgetWithText(NavButton, 'BUILD ROUTE')).onPressed,
      isNull,
    );

    // Second stop via the in-sheet search.
    await tester.tap(find.text('ADD STOP'));
    await tester.pumpAndSettle();
    expect(find.text('ADD A STOP'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Kochi');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Kochi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('BUILD ROUTE'));
    await tester.pumpAndSettle();

    expect(find.text('DISTANCE'), findsOneWidget);
    expect(find.text('RIDE TIME'), findsOneWidget);
    expect(find.text('12 km'), findsWidgets);
    expect(find.text('15 min'), findsOneWidget);

    // Save the trip.
    await tester.ensureVisible(find.text('SAVE TRIP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE TRIP'));
    await tester.pumpAndSettle();
    expect(find.text('Save trip'), findsOneWidget);
    expect(find.text('Munnar to Kochi'), findsOneWidget);

    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(find.text('Saved “Munnar to Kochi” to your trips'), findsOneWidget);
    await _flushSnackBars(tester);

    // Close the planner and load the saved trip from the Saved sheet.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVED'));
    await tester.pumpAndSettle();
    expect(find.text('SAVED TRIPS'), findsOneWidget);
    expect(find.text('Munnar to Kochi'), findsOneWidget);

    await tester.tap(find.text('Munnar to Kochi'));
    await tester.pumpAndSettle();
    expect(find.text('Loaded “Munnar to Kochi” onto the map'), findsOneWidget);
    expect(find.text('12 km · 15 min'), findsOneWidget);
    await _flushSnackBars(tester);

    // Delete the saved trip from the Saved sheet.
    await tester.tap(find.text('SAVED'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete trip'));
    await tester.pumpAndSettle();
    expect(find.text('Delete trip?'), findsOneWidget);
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(find.text('No saved trips yet.'), findsOneWidget);
    await _flushSnackBars(tester);
  });

  testWidgets('offline maps sheet opens with the download controls', (tester) async {
    await _pumpMap(tester);

    await tester.tap(find.text('OFFLINE'));
    await tester.pumpAndSettle();

    expect(find.text('OFFLINE MAPS'), findsOneWidget);
    expect(find.text('DOWNLOAD THIS AREA'), findsOneWidget);
    expect(
      find.text(
        'No offline areas yet. Download the view above before your next ride.',
      ),
      findsOneWidget,
    );
  });
}
