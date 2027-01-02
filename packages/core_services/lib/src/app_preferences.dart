import 'package:shared_preferences/shared_preferences.dart';

import 'ride_history.dart';

/// Local device preferences that survive app restarts.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'onboarding_seen_v1';
  static const _riderNameKey = 'rider_name_v1';
  static const _rideHistoryKey = 'ride_history_v1';
  static const _graphicsSandKey = 'graphics_sand_v1';
  static const _graphicsSandstormsKey = 'graphics_sandstorms_v1';
  static const _graphicsLaunchKey = 'graphics_launch_animation_v1';
  static const _updateDismissedKey = 'update_dismissed_code_v1';
  static const _historyLimit = 20;

  static Future<AppPreferences> load() async {
    return AppPreferences(await SharedPreferences.getInstance());
  }

  bool get hasSeenOnboarding => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> markOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  Future<void> resetOnboarding() => _prefs.remove(_onboardingKey);

  /// Rider handle shown to other riders in a ride room.
  String get riderName => _prefs.getString(_riderNameKey) ?? '';

  Future<void> setRiderName(String name) =>
      _prefs.setString(_riderNameKey, name);

  // Graphics & motion controls.
  /// `full`, `subtle` or `off`.
  String get graphicsSand => _prefs.getString(_graphicsSandKey) ?? 'full';

  Future<void> setGraphicsSand(String level) =>
      _prefs.setString(_graphicsSandKey, level);

  bool get graphicsSandstorms => _prefs.getBool(_graphicsSandstormsKey) ?? true;

  Future<void> setGraphicsSandstorms(bool enabled) =>
      _prefs.setBool(_graphicsSandstormsKey, enabled);

  bool get graphicsLaunchAnimation =>
      _prefs.getBool(_graphicsLaunchKey) ?? true;

  Future<void> setGraphicsLaunchAnimation(bool enabled) =>
      _prefs.setBool(_graphicsLaunchKey, enabled);

  // Update prompt: highest version code the rider chose to skip.
  int get dismissedUpdateCode => _prefs.getInt(_updateDismissedKey) ?? 0;

  Future<void> setDismissedUpdateCode(int versionCode) =>
      _prefs.setInt(_updateDismissedKey, versionCode);

  // Ride history logbook (newest first).
  List<RideHistoryEntry> get rideHistory {
    final raw = _prefs.getStringList(_rideHistoryKey) ?? const [];
    final entries = <RideHistoryEntry>[];
    for (final item in raw) {
      final entry = RideHistoryEntry.tryDecode(item);
      if (entry != null) entries.add(entry);
    }
    return entries;
  }

  Future<void> recordRideStarted(RideHistoryEntry entry) {
    final entries = rideHistory
        .where((e) => !(e.code == entry.code && e.endedAt == null))
        .toList()
      ..insert(0, entry);
    return _writeHistory(entries);
  }

  Future<void> recordRideEnded({required String code, int? riders}) {
    final entries = rideHistory;
    final index =
        entries.indexWhere((e) => e.code == code && e.endedAt == null);
    if (index < 0) return Future.value();
    entries[index] = entries[index].copyWith(
      endedAt: DateTime.now(),
      riders: riders ?? entries[index].riders,
    );
    return _writeHistory(entries);
  }

  Future<void> clearRideHistory() => _prefs.remove(_rideHistoryKey);

  Future<void> _writeHistory(List<RideHistoryEntry> entries) {
    final capped = entries.take(_historyLimit).toList();
    return _prefs
        .setStringList(_rideHistoryKey, [for (final e in capped) e.encode()]);
  }
}
