import 'package:shared_preferences/shared_preferences.dart';

/// Local device preferences that survive app restarts.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'onboarding_seen_v1';
  static const _riderNameKey = 'rider_name_v1';

  static Future<AppPreferences> load() async {
    return AppPreferences(await SharedPreferences.getInstance());
  }

  bool get hasSeenOnboarding => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> markOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  /// Rider handle shown to other riders in a ride room.
  String get riderName => _prefs.getString(_riderNameKey) ?? '';

  Future<void> setRiderName(String name) => _prefs.setString(_riderNameKey, name);
}
