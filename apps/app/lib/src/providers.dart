import 'package:core_services/core_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridden in main() with the loaded instance.
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => throw UnimplementedError('appPreferencesProvider must be overridden'),
);
