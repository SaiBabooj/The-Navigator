import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

NavFx navFxFromPreferences(AppPreferences prefs) {
  final sand = switch (prefs.graphicsSand) {
    'off' => NavSandLevel.off,
    'subtle' => NavSandLevel.subtle,
    _ => NavSandLevel.full,
  };
  return NavFx(
    sand: sand,
    sandstorms: prefs.graphicsSandstorms,
    entryAnimations: prefs.graphicsLaunchAnimation,
  );
}

/// Graphics & motion settings, persisted to [AppPreferences].
class NavFxController extends StateNotifier<NavFx> {
  NavFxController(this._prefs) : super(navFxFromPreferences(_prefs));

  final AppPreferences _prefs;

  void setSand(NavSandLevel level) {
    state = state.copyWith(sand: level);
    _prefs.setGraphicsSand(level.name);
  }

  void setSandstorms(bool enabled) {
    state = state.copyWith(sandstorms: enabled);
    _prefs.setGraphicsSandstorms(enabled);
  }

  void setEntryAnimations(bool enabled) {
    state = state.copyWith(entryAnimations: enabled);
    _prefs.setGraphicsLaunchAnimation(enabled);
  }
}

final navFxProvider = StateNotifierProvider<NavFxController, NavFx>(
  (ref) => NavFxController(ref.watch(appPreferencesProvider)),
);

/// Local logbook of hosted and joined rides.
class RideHistoryController extends StateNotifier<List<RideHistoryEntry>> {
  RideHistoryController(this._prefs) : super(_prefs.rideHistory);

  final AppPreferences _prefs;

  void refresh() {
    state = _prefs.rideHistory;
  }

  Future<void> clear() async {
    await _prefs.clearRideHistory();
    state = _prefs.rideHistory;
  }
}

final rideHistoryProvider =
    StateNotifierProvider<RideHistoryController, List<RideHistoryEntry>>(
  (ref) => RideHistoryController(ref.watch(appPreferencesProvider)),
);

/// Rider handle shared between Home, Settings and the ride lobby.
class RiderNameController extends StateNotifier<String> {
  RiderNameController(this._prefs) : super(_prefs.riderName);

  final AppPreferences _prefs;

  Future<void> save(String raw) async {
    final name = raw.trim();
    if (name.isEmpty) return;
    state = name;
    await _prefs.setRiderName(name);
  }
}

final riderNameProvider = StateNotifierProvider<RiderNameController, String>(
  (ref) => RiderNameController(ref.watch(appPreferencesProvider)),
);
