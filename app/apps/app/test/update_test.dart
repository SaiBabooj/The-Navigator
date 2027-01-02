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

const _newerUpdate = UpdateInfo(
  versionName: '0.3.0',
  versionCode: 5,
  apkUrl: 'https://github.com/SaiBabooj/The-Navigator/releases/download/v0.3.0/Navigator.apk',
  notes: 'Faster charts and smoother dunes.',
  publishedAt: '2027-02-01',
);

class _FakeUpdateService implements UpdateService {
  _FakeUpdateService({this.info, this.installResult = 'started'});

  final UpdateInfo? info;
  final String installResult;
  int checkCalls = 0;
  final installed = <UpdateInfo>[];

  @override
  Future<UpdateInfo?> checkForUpdate({required int currentVersionCode}) async {
    checkCalls++;
    final candidate = info;
    if (candidate == null || candidate.versionCode <= currentVersionCode) {
      return null;
    }
    return candidate;
  }

  @override
  Future<String> install(UpdateInfo info) async {
    installed.add(info);
    return installResult;
  }
}

Future<void> _pumpApp(
  WidgetTester tester,
  _FakeUpdateService service, {
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'onboarding_seen_v1': true,
    'graphics_sand_v1': 'off',
    'graphics_sandstorms_v1': false,
    ...prefs,
  });
  final preferences = await AppPreferences.load();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(preferences),
        mapCanvasBuilderProvider.overrideWithValue(
          (context, {required onMapCreated, required onStyleLoaded}) =>
              const ColoredBox(color: Color(0xFFF4E8C8)),
        ),
        updateServiceProvider.overrideWithValue(service),
        // Audio plugins need platform channels; keep playback silent in tests.
        audioBackendProvider.overrideWithValue(_SilentAudioBackend()),
      ],
      child: const NavigatorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('UpdateInfo.tryParse', () {
    test('accepts a complete manifest', () {
      final info = UpdateInfo.tryParse({
        'versionName': '0.3.0',
        'versionCode': 5,
        'apkUrl': 'https://example.com/app.apk',
        'notes': 'Shiny.',
        'publishedAt': '2027-02-01',
      });
      expect(info, isNotNull);
      expect(info!.versionName, '0.3.0');
      expect(info.versionCode, 5);
      expect(info.apkUrl, 'https://example.com/app.apk');
      expect(info.notes, 'Shiny.');
      expect(info.publishedAt, '2027-02-01');
    });

    test('defaults optional text fields', () {
      final info = UpdateInfo.tryParse({
        'versionName': '0.3.0',
        'versionCode': 5,
        'apkUrl': 'https://example.com/app.apk',
      });
      expect(info, isNotNull);
      expect(info!.notes, '');
      expect(info.publishedAt, '');
    });

    test('rejects malformed manifests', () {
      expect(UpdateInfo.tryParse(null), isNull);
      expect(UpdateInfo.tryParse('nope'), isNull);
      expect(
        UpdateInfo.tryParse({
          'versionName': '',
          'versionCode': 5,
          'apkUrl': 'https://example.com/app.apk',
        }),
        isNull,
      );
      expect(
        UpdateInfo.tryParse({
          'versionName': '0.3.0',
          'versionCode': '5',
          'apkUrl': 'https://example.com/app.apk',
        }),
        isNull,
      );
      expect(
        UpdateInfo.tryParse({
          'versionName': '0.3.0',
          'versionCode': 0,
          'apkUrl': 'https://example.com/app.apk',
        }),
        isNull,
      );
      expect(
        UpdateInfo.tryParse({
          'versionName': '0.3.0',
          'versionCode': 5,
          'apkUrl': 'http://example.com/app.apk',
        }),
        isNull,
      );
      expect(
        UpdateInfo.tryParse({
          'versionName': '0.3.0',
          'versionCode': 5,
        }),
        isNull,
      );
    });
  });

  group('HttpUpdateService.checkForUpdate', () {
    HttpUpdateService serviceReturning(Object? payload) => HttpUpdateService(
          manifestUrl: 'https://example.com/latest.json',
          fetchJson: (_) async => payload,
        );

    test('returns a newer release', () async {
      final info = await serviceReturning({
        'versionName': '0.3.0',
        'versionCode': 5,
        'apkUrl': 'https://example.com/app.apk',
      }).checkForUpdate(currentVersionCode: 2);
      expect(info?.versionCode, 5);
    });

    test('ignores same, older, invalid and failed manifests', () async {
      final same = await serviceReturning({
        'versionName': '0.2.0',
        'versionCode': 2,
        'apkUrl': 'https://example.com/app.apk',
      }).checkForUpdate(currentVersionCode: 2);
      expect(same, isNull);

      final older = await serviceReturning({
        'versionName': '0.1.0',
        'versionCode': 1,
        'apkUrl': 'https://example.com/app.apk',
      }).checkForUpdate(currentVersionCode: 2);
      expect(older, isNull);

      final bad = await serviceReturning({
        'versionName': '0.3.0',
        'versionCode': 5,
        'apkUrl': 'ftp://example.com/app.apk',
      }).checkForUpdate(currentVersionCode: 2);
      expect(bad, isNull);

      final throwing = HttpUpdateService(
        manifestUrl: 'https://example.com/latest.json',
        fetchJson: (_) async => throw Exception('offline'),
      );
      expect(
        await throwing.checkForUpdate(currentVersionCode: 2),
        isNull,
      );
    });

    test('fetches from the configured manifest URL', () async {
      String? requested;
      final service = HttpUpdateService(
        manifestUrl: 'https://example.com/custom.json',
        fetchJson: (url) async {
          requested = url;
          return {
            'versionName': '0.2.0',
            'versionCode': 2,
            'apkUrl': 'https://example.com/app.apk',
          };
        },
      );
      await service.checkForUpdate(currentVersionCode: 1);
      expect(requested, 'https://example.com/custom.json');
    });
  });

  group('HttpUpdateService.install', () {
    test('passes the APK URL to the native channel', () async {
      String? method;
      Object? arguments;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_systemChannel, (call) async {
        method = call.method;
        arguments = call.arguments;
        return 'needs_permission';
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_systemChannel, null),
      );

      final status =
          await HttpUpdateService().install(_newerUpdate);
      expect(status, 'needs_permission');
      expect(method, 'installUpdate');
      expect(
        (arguments as Map)['url'],
        _newerUpdate.apkUrl,
      );
    });

    test('maps platform errors to failed', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_systemChannel, (call) async {
        throw PlatformException(code: 'bad_url');
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_systemChannel, null),
      );

      expect(await HttpUpdateService().install(_newerUpdate), 'failed');
    });
  });

  group('Update prompt', () {
    testWidgets('shows the dialog for a newer release', (tester) async {
      final service = _FakeUpdateService(info: _newerUpdate);
      await _pumpApp(tester, service);

      expect(find.text('NEW CHARTS AVAILABLE'), findsOneWidget);
      expect(
        find.text('Version 0.3.0 is ready for the open road.'),
        findsOneWidget,
      );
      expect(find.text('Faster charts and smoother dunes.'), findsOneWidget);
      expect(find.text('LATER'), findsOneWidget);
      expect(find.text('UPDATE'), findsOneWidget);
      expect(service.checkCalls, 1);
    });

    testWidgets('does nothing when the manifest has no newer release',
        (tester) async {
      final service = _FakeUpdateService();
      await _pumpApp(tester, service);

      expect(find.text('NEW CHARTS AVAILABLE'), findsNothing);
      expect(find.text('WHERE TO, RIDER?'), findsOneWidget);
      expect(service.checkCalls, 1);
    });

    testWidgets('LATER remembers the skipped version code', (tester) async {
      final service = _FakeUpdateService(info: _newerUpdate);
      await _pumpApp(tester, service);

      await tester.tap(find.text('LATER'));
      await tester.pumpAndSettle();

      expect(find.text('NEW CHARTS AVAILABLE'), findsNothing);
      expect(service.installed, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('update_dismissed_code_v1'), 5);
    });

    testWidgets('a skipped version is not prompted again', (tester) async {
      final service = _FakeUpdateService(info: _newerUpdate);
      await _pumpApp(
        tester,
        service,
        prefs: {'update_dismissed_code_v1': 5},
      );

      expect(find.text('NEW CHARTS AVAILABLE'), findsNothing);
    });

    testWidgets('UPDATE installs and confirms the download start',
        (tester) async {
      final service = _FakeUpdateService(info: _newerUpdate);
      await _pumpApp(tester, service);

      await tester.tap(find.text('UPDATE'));
      await tester.pumpAndSettle();

      expect(service.installed, [_newerUpdate]);
      expect(
        find.text('Downloading update — the installer opens when it finishes.'),
        findsOneWidget,
      );
    });

    testWidgets('needs_permission explains the settings screen',
        (tester) async {
      final service = _FakeUpdateService(
        info: _newerUpdate,
        installResult: 'needs_permission',
      );
      await _pumpApp(tester, service);

      await tester.tap(find.text('UPDATE'));
      await tester.pumpAndSettle();

      expect(service.installed, [_newerUpdate]);
      expect(
        find.textContaining('Allow installs from The Navigator'),
        findsOneWidget,
      );
    });

    testWidgets('a native updateFailed event surfaces a snackbar',
        (tester) async {
      final service = _FakeUpdateService(info: _newerUpdate);
      await _pumpApp(tester, service);

      await tester.tap(find.text('UPDATE'));
      await tester.pumpAndSettle();
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'thenavigator/system',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('updateFailed'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Update download failed — try again later.'),
        findsOneWidget,
      );
    });
  });
}
