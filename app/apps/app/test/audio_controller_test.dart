import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:navigator_app/src/audio/audio_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingBackend implements AudioBackend {
  final calls = <String>[];
  final music = <(String, double)>[];
  final sfx = <(String, double)>[];
  double? lastMusicVolume;

  @override
  Future<void> playMusic(String asset, {required double volume}) async {
    calls.add('playMusic');
    music.add((asset, volume));
  }

  @override
  Future<void> stopMusic() async {
    calls.add('stopMusic');
  }

  @override
  Future<void> setMusicVolume(double volume) async {
    calls.add('setMusicVolume');
    lastMusicVolume = volume;
  }

  @override
  Future<void> pauseMusic() async {
    calls.add('pauseMusic');
  }

  @override
  Future<void> resumeMusic() async {
    calls.add('resumeMusic');
  }

  @override
  Future<void> playSfx(String asset, {required double volume}) async {
    calls.add('playSfx');
    sfx.add((asset, volume));
  }

  @override
  Future<void> dispose() async {}
}

Future<AudioController> _build(
  _RecordingBackend backend, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await AppPreferences.load();
  final controller = AudioController(preferences, backend);
  await pumpEventQueue();
  return controller;
}

void main() {
  group('AudioController', () {
    test('starts the default ambient loop softly on launch', () async {
      final backend = _RecordingBackend();
      final controller = await _build(backend);

      expect(controller.state.musicEnabled, isTrue);
      expect(controller.state.soundsEnabled, isTrue);
      expect(controller.state.track, NavMusicTrack.duneDrift);
      expect(controller.state.musicVolume, 0.45);
      expect(controller.state.sfxVolume, 0.6);
      expect(backend.music, [('audio/music/dune_drift.mp3', 0.45)]);
    });

    test('saved settings keep music and cues silent', () async {
      final backend = _RecordingBackend();
      final controller = await _build(
        backend,
        prefs: {
          'audio_music_enabled_v1': false,
          'audio_sounds_enabled_v1': false,
          'audio_track_v1': 'caravan_dusk',
          'audio_music_volume_v1': 0.2,
          'audio_sfx_volume_v1': 0.3,
        },
      );

      expect(controller.state.musicEnabled, isFalse);
      expect(controller.state.soundsEnabled, isFalse);
      expect(controller.state.track, NavMusicTrack.caravanDusk);
      expect(controller.state.musicVolume, 0.2);
      expect(controller.state.sfxVolume, 0.3);
      expect(backend.music, isEmpty);
      expect(backend.calls, ['stopMusic']);

      controller.playCue(NavCue.tap);
      controller.playCue(NavCue.sandstorm);
      await pumpEventQueue();
      expect(backend.sfx, isEmpty);
    });

    test('switching tracks, toggling music and volume persist', () async {
      final backend = _RecordingBackend();
      final controller = await _build(backend);
      final prefs = await SharedPreferences.getInstance();

      controller.setTrack(NavMusicTrack.caravanDusk);
      await pumpEventQueue();
      expect(backend.music.last, ('audio/music/caravan_dusk.mp3', 0.45));
      expect(prefs.getString('audio_track_v1'), 'caravan_dusk');

      controller.setMusicEnabled(false);
      await pumpEventQueue();
      expect(backend.calls.last, 'stopMusic');
      expect(prefs.getBool('audio_music_enabled_v1'), isFalse);

      controller.setMusicEnabled(true);
      await pumpEventQueue();
      expect(backend.music.last, ('audio/music/caravan_dusk.mp3', 0.45));
      expect(prefs.getBool('audio_music_enabled_v1'), isTrue);

      controller.setMusicVolume(0.7);
      await pumpEventQueue();
      expect(backend.lastMusicVolume, 0.7);
      expect(prefs.getDouble('audio_music_volume_v1'), 0.7);

      controller.setTrack(NavMusicTrack.duneDrift);
      await pumpEventQueue();
      expect(backend.music.last, ('audio/music/dune_drift.mp3', 0.7));
      expect(prefs.getString('audio_track_v1'), 'dune_drift');
    });

    test('cues follow the sound toggle and effects volume', () async {
      final backend = _RecordingBackend();
      final controller = await _build(backend);
      final prefs = await SharedPreferences.getInstance();

      controller.playCue(NavCue.tap);
      controller.playCue(NavCue.sandstorm);
      await pumpEventQueue();
      expect(backend.sfx, hasLength(2));
      expect(backend.sfx[0], ('audio/sfx/tap.wav', 0.6));
      expect(backend.sfx[1].$1, 'audio/sfx/sandstorm.mp3');
      expect(backend.sfx[1].$2, closeTo(0.51, 1e-9));

      controller.setSfxVolume(0.5);
      await pumpEventQueue();
      expect(prefs.getDouble('audio_sfx_volume_v1'), 0.5);

      controller.setSoundsEnabled(false);
      await pumpEventQueue();
      expect(prefs.getBool('audio_sounds_enabled_v1'), isFalse);
      controller.playCue(NavCue.tap);
      await pumpEventQueue();
      expect(backend.sfx, hasLength(2));
    });

    test('music pauses in the background and resumes on return', () async {
      final backend = _RecordingBackend();
      final controller = await _build(backend);

      controller.handleLifecycle(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(backend.calls.last, 'pauseMusic');

      controller.handleLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(backend.calls.last, 'resumeMusic');

      controller.setMusicEnabled(false);
      await pumpEventQueue();
      final before = backend.calls.length;
      controller.handleLifecycle(AppLifecycleState.paused);
      controller.handleLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(backend.calls.length, before);
    });
  });

  group('PressScale sound cues', () {
    Future<List<NavCue>> pumpPressScale(
      WidgetTester tester, {
      required VoidCallback onTap,
    }) async {
      final cues = <NavCue>[];
      await tester.pumpWidget(
        MaterialApp(
          home: NavSoundScope(
            onCue: cues.add,
            child: Center(
              child: PressScale(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: const SizedBox(width: 200, height: 120),
                ),
              ),
            ),
          ),
        ),
      );
      return cues;
    }

    testWidgets('a stationary tap fires one gentle click', (tester) async {
      var taps = 0;
      final cues = await pumpPressScale(tester, onTap: () => taps++);

      await tester.tap(find.byType(PressScale));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(cues, [NavCue.tap]);

      await tester.tap(find.byType(PressScale));
      await tester.pumpAndSettle();
      expect(taps, 2);
      expect(cues, [NavCue.tap, NavCue.tap]);
    });

    testWidgets('a drag stays silent', (tester) async {
      final cues = await pumpPressScale(tester, onTap: () {});

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PressScale)),
      );
      await gesture.moveBy(const Offset(60, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cues, isEmpty);
    });
  });
}
