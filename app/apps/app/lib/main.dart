import 'package:core_services/core_services.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';
import 'src/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await AppPreferences.load();
  try {
    await Supabase.initialize(
      url: kSupabaseUrl,
      publishableKey: kSupabasePublishableKey,
    );
  } catch (_) {
    // Ride rooms stay unavailable, but the rest of the app still boots offline.
  }
  // Keep the native compass-bird launch screen up for one extra second.
  await Future<void>.delayed(const Duration(seconds: 1));
  runApp(
    ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(preferences),
        roomQrBuilderProvider.overrideWithValue(
          (context, {required code, roomName}) =>
              RoomQrCard(code: code, roomName: roomName),
        ),
      ],
      child: const NavigatorApp(),
    ),
  );
}
