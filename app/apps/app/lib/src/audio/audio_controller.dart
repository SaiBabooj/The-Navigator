import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ambient loops available to the rider.
enum NavMusicTrack {
  duneDrift(
    'dune_drift',
    'Dune Drift',
    'Slow wind, warm drone and a quiet heartbeat',
    'audio/music/dune_drift.mp3',
  ),
  caravanDusk(
    'caravan_dusk',
    'Caravan Dusk',
    'A soft hand-drum pulse under the stars',
    'audio/music/caravan_dusk.mp3',
  );

  const NavMusicTrack(this.id, this.title, this.subtitle, this.asset);

  final String id;
  final String title;
  final String subtitle;
  final String asset;

  static NavMusicTrack fromId(String? id) => values.firstWhere(
        (track) => track.id == id,
        orElse: () => duneDrift,
      );
}

class AudioSettings {
  const AudioSettings({
    required this.musicEnabled,
    required this.soundsEnabled,
    required this.track,
    required this.musicVolume,
    required this.sfxVolume,
  });

  final bool musicEnabled;
  final bool soundsEnabled;
  final NavMusicTrack track;
  final double musicVolume;
  final double sfxVolume;

  AudioSettings copyWith({
    bool? musicEnabled,
    bool? soundsEnabled,
    NavMusicTrack? track,
    double? musicVolume,
    double? sfxVolume,
  }) {
    return AudioSettings(
      musicEnabled: musicEnabled ?? this.musicEnabled,
      soundsEnabled: soundsEnabled ?? this.soundsEnabled,
      track: track ?? this.track,
      musicVolume: musicVolume ?? this.musicVolume,
      sfxVolume: sfxVolume ?? this.sfxVolume,
    );
  }
}

/// Thin seam over the audio plugin so tests never touch platform channels.
abstract class AudioBackend {
  Future<void> playMusic(String asset, {required double volume});
  Future<void> stopMusic();
  Future<void> setMusicVolume(double volume);
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> playSfx(String asset, {required double volume});
  Future<void> dispose();
}

class AudioplayersBackend implements AudioBackend {
  final AudioPlayer _music = AudioPlayer(playerId: 'navigator-music');
  final AudioPlayer _click = AudioPlayer(playerId: 'navigator-click');
  final AudioPlayer _storm = AudioPlayer(playerId: 'navigator-storm');

  bool _initialized = false;
  bool _disposed = false;
  String? _playing;
  double _volume = 0.45;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;
    await _music.setReleaseMode(ReleaseMode.loop);
    await _click.setPlayerMode(PlayerMode.lowLatency);
    await _click.setReleaseMode(ReleaseMode.stop);
    await _storm.setReleaseMode(ReleaseMode.stop);
  }

  @override
  Future<void> playMusic(String asset, {required double volume}) async {
    if (_disposed) return;
    await _ensureInit();
    _volume = volume.clamp(0.0, 1.0);
    if (_playing == asset) {
      await _music.resume();
      await _music.setVolume(_volume);
      return;
    }
    _playing = asset;
    await _music.stop();
    await _music.play(AssetSource(asset), volume: 0);
    // Fade in softly so a cold start never surprises the rider.
    for (var step = 1; step <= 8; step++) {
      if (_disposed || _playing != asset) return;
      await Future<void>.delayed(const Duration(milliseconds: 110));
      if (_disposed || _playing != asset) return;
      await _music.setVolume(_volume * step / 8);
    }
  }

  @override
  Future<void> stopMusic() async {
    _playing = null;
    if (_disposed) return;
    await _music.stop();
  }

  @override
  Future<void> setMusicVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    if (_disposed || _playing == null) return;
    await _music.setVolume(_volume);
  }

  @override
  Future<void> pauseMusic() async {
    if (_disposed) return;
    await _music.pause();
  }

  @override
  Future<void> resumeMusic() async {
    if (_disposed || _playing == null) return;
    await _music.resume();
  }

  @override
  Future<void> playSfx(String asset, {required double volume}) async {
    if (_disposed) return;
    await _ensureInit();
    final player = asset.endsWith('.wav') ? _click : _storm;
    await player.stop();
    await player.play(AssetSource(asset), volume: volume.clamp(0.0, 1.0));
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _playing = null;
    await _music.dispose();
    await _click.dispose();
    await _storm.dispose();
  }
}

/// Owns playback and keeps it in step with the rider's sound settings.
class AudioController extends StateNotifier<AudioSettings> {
  AudioController(this._prefs, this._backend)
      : super(
          AudioSettings(
            musicEnabled: _prefs.audioMusicEnabled,
            soundsEnabled: _prefs.audioSoundsEnabled,
            track: NavMusicTrack.fromId(_prefs.audioTrack),
            musicVolume: _prefs.audioMusicVolume,
            sfxVolume: _prefs.audioSfxVolume,
          ),
        ) {
    _syncMusic();
  }

  final AppPreferences _prefs;
  final AudioBackend _backend;

  void _guard(Future<void> Function() action) {
    unawaited(action().catchError((Object _) {}));
  }

  void _syncMusic() {
    if (state.musicEnabled) {
      final track = state.track;
      final volume = state.musicVolume;
      _guard(() => _backend.playMusic(track.asset, volume: volume));
    } else {
      _guard(_backend.stopMusic);
    }
  }

  void setMusicEnabled(bool enabled) {
    state = state.copyWith(musicEnabled: enabled);
    _prefs.setAudioMusicEnabled(enabled);
    _syncMusic();
  }

  void setTrack(NavMusicTrack track) {
    state = state.copyWith(track: track);
    _prefs.setAudioTrack(track.id);
    _syncMusic();
  }

  void setMusicVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    state = state.copyWith(musicVolume: clamped);
    _prefs.setAudioMusicVolume(clamped);
    if (clamped > 0) {
      _guard(() => _backend.setMusicVolume(clamped));
    }
  }

  void setSoundsEnabled(bool enabled) {
    state = state.copyWith(soundsEnabled: enabled);
    _prefs.setAudioSoundsEnabled(enabled);
  }

  void setSfxVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    state = state.copyWith(sfxVolume: clamped);
    _prefs.setAudioSfxVolume(clamped);
  }

  void playCue(NavCue cue) {
    if (!state.soundsEnabled) return;
    final (asset, gain) = switch (cue) {
      NavCue.tap => ('audio/sfx/tap.wav', 1.0),
      NavCue.sandstorm => ('audio/sfx/sandstorm.mp3', 0.85),
    };
    final volume = (state.sfxVolume * gain).clamp(0.0, 1.0);
    _guard(() => _backend.playSfx(asset, volume: volume));
  }

  void handleLifecycle(AppLifecycleState lifecycle) {
    if (!state.musicEnabled) return;
    if (lifecycle == AppLifecycleState.paused) {
      _guard(_backend.pauseMusic);
    } else if (lifecycle == AppLifecycleState.resumed) {
      _guard(_backend.resumeMusic);
    }
  }
}

final audioBackendProvider = Provider<AudioBackend>((ref) {
  final backend = AudioplayersBackend();
  ref.onDispose(backend.dispose);
  return backend;
});

final audioControllerProvider =
    StateNotifierProvider<AudioController, AudioSettings>(
  (ref) => AudioController(
    ref.watch(appPreferencesProvider),
    ref.watch(audioBackendProvider),
  ),
);
