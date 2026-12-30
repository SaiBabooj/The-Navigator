import 'package:shared_preferences/shared_preferences.dart';

/// Local device preferences that survive app restarts.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'onboarding_seen_v1';

  static Future<AppPreferences> load() async {
    return AppPreferences(await SharedPreferences.getInstance());
  }

  bool get hasSeenOnboarding => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> markOnboardingSeen() => _prefs.setBool(_onboardingKey, true);
}
