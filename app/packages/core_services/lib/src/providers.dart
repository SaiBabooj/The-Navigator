import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_preferences.dart';

/// Overridden in main() with the loaded instance.
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) =>
      throw UnimplementedError('appPreferencesProvider must be overridden'),
);
