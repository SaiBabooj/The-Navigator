import 'dart:convert';

import 'package:core_services/core_services.dart';
import 'package:feature_map/feature_map.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:navigator_app/src/app.dart';
import 'package:navigator_app/src/audio/audio_controller.dart';
import 'package:navigator_app/src/update/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _systemChannel = MethodChannel('thenavigator/system');

class _NoUpdateService implements UpdateService {
  @override
  Future<UpdateInfo?> checkForUpdate({required int currentVersionCode}) async =>
      null;

  @override
  Future<String> install(UpdateInfo info) async => 'started';
}

class _SilentAudioBackend implements AudioBackend {
  @override
  Future<void> playMusic(String asset, {required double volume}) async {}

  @override
  Future<void> stopMusic() async {}

  @override
  Future<void> setMusicVolume(double volume) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> playSfx(String asset, {required double volume}) async {}

  @override
  Future<void> dispose() async {}
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required bool onboardingSeen,
  Map<String, Object> prefs = const {},
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    if (onboardingSeen) 'onboarding_seen_v1': true,
    // Keep ambient FX off so pumpAndSettle can settle; FX have their own tests.
    'graphics_sand_v1': 'off',
    'graphics_sandstorms_v1': false,
    ...prefs,
  });
  final preferences = await AppPreferences.load();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(preferences),
        // The native map platform view cannot be created in the test harness.
        mapCanvasBuilderProvider.overrideWithValue(
          (context, {required onMapCreated, required onStyleLoaded}) =>
              const ColoredBox(color: Color(0xFFF4E8C8)),
        ),
        // Never hit the network or show the update dialog in shell tests.
        updateServiceProvider.overrideWithValue(_NoUpdateService()),
        // Audio plugins need platform channels; keep playback silent in tests.
        audioBackendProvider.overrideWithValue(_SilentAudioBackend()),
      ],
      child: const NavigatorApp(),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

String _encodedHistory({
  String code = 'ABC234',
  String roomName = 'Dawn ridge run',
  String role = 'host',
  DateTime? startedAt,
  DateTime? endedAt,
}) {
  return jsonEncode({
    'code': code,
    'room_name': roomName,
    'role': role,
    'started_at': (startedAt ?? DateTime.now()).toIso8601String(),
    if (endedAt != null) 'ended_at': endedAt.toIso8601String(),
    'riders': 3,
  });
}

void main() {
  testWidgets('walks through onboarding and lands on Home', (tester) async {
    await _pumpApp(tester, onboardingSeen: false);

    expect(find.text('CHARTS FOR THE OPEN ROAD'), findsOneWidget);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR ROAD KIT'), findsOneWidget);
    for (final label in ['HOME', 'MAP', 'RIDE', 'SCAN', 'RIDERS']) {
      expect(find.text(label), findsWidgets);
    }

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('BEFORE YOU RIDE'), findsOneWidget);

    await tester.tap(find.text('START THE RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('WHERE TO, RIDER?'), findsOneWidget);
  });

  testWidgets('skip finishes onboarding and marks it seen', (tester) async {
    await _pumpApp(tester, onboardingSeen: false);

    await tester.tap(find.text('SKIP'));
    await tester.pumpAndSettle();

    expect(find.text('WHERE TO, RIDER?'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_seen_v1'), isTrue);
  });

  testWidgets('opens on Home with quick actions and an empty logbook',
      (tester) async {
    await _pumpApp(tester, onboardingSeen: true);

    expect(find.text('WHERE TO, RIDER?'), findsOneWidget);
    expect(find.text('RIDE NOW'), findsOneWidget);
    expect(find.text('LEAD A RIDE'), findsOneWidget);
    expect(find.text('JOIN A RIDE'), findsOneWidget);
    expect(find.text('PLAN A ROUTE'), findsOneWidget);
    expect(find.text('NEARBY RIDERS'), findsOneWidget);
    expect(find.text('PHASE 4'), findsOneWidget);
    expect(find.text('RECENT RIDES'), findsOneWidget);
    expect(find.text('YOUR LOGBOOK'), findsOneWidget);
    expect(
      find.text('No rides logged yet. Lead or join a room and it lands here.'),
      findsOneWidget,
    );
  });

  testWidgets('quick actions and bottom tabs switch modules', (tester) async {
    await _pumpApp(tester, onboardingSeen: true);

    await tester.tap(find.text('JOIN A RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('JOIN A RIDE IN ONE SCAN'), findsOneWidget);

    await _tapTab(tester, 'HOME');
    await tester.tap(find.text('LEAD A RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('LEAD THE RIDE, TOGETHER'), findsOneWidget);

    await _tapTab(tester, 'HOME');
    await tester.tap(find.text('PLAN A ROUTE'));
    await tester.pumpAndSettle();
    expect(find.text('Search places, towns, landmarks'), findsOneWidget);
    expect(find.text('PLAN'), findsOneWidget);
    expect(find.text('SAVED'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);

    await _tapTab(tester, 'HOME');
    await tester.tap(find.text('NEARBY RIDERS'));
    await tester.pumpAndSettle();
    expect(find.text('RIDERS NEAR YOU'), findsOneWidget);

    await _tapTab(tester, 'MAP');
    expect(find.text('Search places, towns, landmarks'), findsOneWidget);
    await _tapTab(tester, 'RIDE');
    expect(find.text('LEAD THE RIDE, TOGETHER'), findsOneWidget);
    await _tapTab(tester, 'SCAN');
    expect(find.text('JOIN A RIDE IN ONE SCAN'), findsOneWidget);
    await _tapTab(tester, 'RIDERS');
    expect(find.text('RIDERS NEAR YOU'), findsOneWidget);
    await _tapTab(tester, 'HOME');
    expect(find.text('WHERE TO, RIDER?'), findsOneWidget);
  });

  testWidgets('brand chip opens Start page and segments switch modules',
      (tester) async {
    await _pumpApp(tester, onboardingSeen: true);

    await tester.tap(find.text('THE NAVIGATOR'));
    await tester.pumpAndSettle();
    expect(find.text('START'), findsOneWidget);
    expect(find.text('YOUR ROAD KIT'), findsOneWidget);
    for (final label in ['HOME', 'MAP', 'RIDE', 'SCAN', 'RIDERS']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('SCAN'));
    await tester.pumpAndSettle();
    expect(find.text('JOIN A RIDE IN ONE SCAN'), findsOneWidget);

    await tester.tap(find.text('MAP'));
    await tester.pumpAndSettle();
    expect(find.text('Search places, towns, landmarks'), findsOneWidget);

    await tester.tap(find.text('THE NAVIGATOR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RIDERS'));
    await tester.pumpAndSettle();
    expect(find.text('RIDERS NEAR YOU'), findsOneWidget);
  });

  testWidgets('pull to refresh runs a sandstorm and confirms', (tester) async {
    await _pumpApp(
      tester,
      onboardingSeen: true,
      prefs: {'graphics_sandstorms_v1': true},
    );

    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, 500),
      touchSlopY: 0,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Dusted off — all caught up'), findsOneWidget);
  });

  testWidgets('home lists recent rides and tapping one reopens the invite',
      (tester) async {
    await _pumpApp(
      tester,
      onboardingSeen: true,
      prefs: {
        'ride_history_v1': [
          _encodedHistory(
            code: 'ZXY987',
            roomName: 'Sunset dunes loop',
            startedAt: DateTime.now().subtract(const Duration(hours: 3)),
          ),
        ],
      },
    );

    expect(find.text('Sunset dunes loop'), findsOneWidget);
    expect(find.textContaining('ZXY987'), findsOneWidget);

    await tester.tap(find.text('Sunset dunes loop'));
    await tester.pumpAndSettle();
    expect(find.text('JOIN ROOM'), findsOneWidget);
    expect(find.text('ZXY987'), findsOneWidget);
  });

  testWidgets('settings control graphics, permissions, history and profile',
      (tester) async {
    var openSettingsCalls = 0;
    final requested = <String>[];
    var cameraGranted = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_systemChannel, (call) async {
      final args = call.arguments as Map?;
      final permission = args?['permission'] as String?;
      switch (call.method) {
        case 'permissionStatus':
          return permission == 'location' || cameraGranted
              ? 'granted'
              : 'denied';
        case 'requestPermission':
          requested.add(permission ?? '');
          if (permission == 'camera') cameraGranted = true;
          return 'granted';
        case 'openAppSettings':
          openSettingsCalls++;
          return true;
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_systemChannel, null),
    );

    await _pumpApp(
      tester,
      onboardingSeen: true,
      prefs: {
        'rider_name_v1': 'Meera',
        'ride_history_v1': [
          _encodedHistory(
            code: 'ABC234',
            roomName: 'Dawn ridge run',
            startedAt: DateTime.now().subtract(const Duration(hours: 2)),
            endedAt: DateTime.now().subtract(const Duration(hours: 1)),
          ),
        ],
      },
    );

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('SETTINGS'), findsWidgets);
    expect(find.text('GRAPHICS & MOTION'), findsOneWidget);
    expect(find.text('SOUND & MUSIC'), findsOneWidget);
    expect(find.text('PERMISSIONS'), findsOneWidget);
    expect(find.text('RIDE HISTORY'), findsOneWidget);
    expect(find.text('RIDER & APP'), findsOneWidget);

    // Permissions reflect the native channel.
    expect(find.text('GRANTED'), findsOneWidget);
    expect(find.text('NOT GRANTED'), findsOneWidget);
    await tester.tap(find.text('ALLOW'));
    await tester.pumpAndSettle();
    expect(requested, ['camera']);
    expect(find.text('GRANTED'), findsNWidgets(2));
    expect(find.text('ALLOW'), findsNothing);
    await tester.tap(find.byIcon(Icons.open_in_new).first);
    await tester.pumpAndSettle();
    expect(openSettingsCalls, 1);

    // Sand level picker persists.
    expect(
      find.text('Still parchment — easiest on the battery.'),
      findsOneWidget,
    );
    await tester.tap(find.text('SUBTLE'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Calmer motion with lighter sand.'), findsOneWidget);
    await tester.tap(find.text('FULL'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Living dunes, drifting sand and wind streaks.'),
      findsOneWidget,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('graphics_sand_v1'), 'full');
    await tester.tap(find.text('OFF'));
    await tester.pumpAndSettle();
    expect(prefs.getString('graphics_sand_v1'), 'off');

    // Music, track and sound toggles persist.
    expect(find.byType(Slider), findsNWidgets(2));
    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(3));
    await tester.tap(switches.at(0));
    await tester.pumpAndSettle();
    expect(prefs.getBool('graphics_sandstorms_v1'), isTrue);
    await tester.tap(switches.at(1));
    await tester.pumpAndSettle();
    expect(prefs.getBool('audio_music_enabled_v1'), isFalse);
    await tester.tap(switches.at(2));
    await tester.pumpAndSettle();
    expect(prefs.getBool('audio_sounds_enabled_v1'), isFalse);
    await tester.tap(find.text('CARAVAN DUSK'));
    await tester.pumpAndSettle();
    expect(prefs.getString('audio_track_v1'), 'caravan_dusk');

    // History shows the logbook entry and clearing removes it.
    await tester.scrollUntilVisible(
      find.text('CLEAR HISTORY'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Dawn ridge run'), findsOneWidget);
    expect(find.textContaining('ABC234'), findsOneWidget);
    await tester.tap(find.text('CLEAR HISTORY'));
    await tester.pumpAndSettle();
    expect(find.text('Clear ride history?'), findsOneWidget);
    await tester.tap(find.text('CLEAR'));
    await tester.pumpAndSettle();
    expect(find.text('Dawn ridge run'), findsNothing);
    expect(prefs.containsKey('ride_history_v1'), isFalse);

    // Rider name saves.
    final field = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Rider name',
    );
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'Arjun');
    await tester.ensureVisible(find.widgetWithText(InkWell, 'SAVE'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'SAVE'));
    await tester.pumpAndSettle();
    expect(prefs.getString('rider_name_v1'), 'Arjun');
  });

  testWidgets('replay welcome returns to onboarding', (tester) async {
    await _pumpApp(tester, onboardingSeen: true);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('REPLAY WELCOME'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('REPLAY WELCOME'));
    await tester.pumpAndSettle();

    expect(find.text('CHARTS FOR THE OPEN ROAD'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_seen_v1'), isNull);
  });
}
