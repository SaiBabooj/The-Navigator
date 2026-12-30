import 'package:feature_map/feature_map.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:feature_request/feature_request.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'onboarding/onboarding_page.dart';
import 'providers.dart';
import 'shell/home_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(appPreferencesProvider);
  return GoRouter(
    initialLocation: preferences.hasSeenOnboarding ? '/map' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/map', builder: (context, state) => const MapPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/navigator', builder: (context, state) => const NavigatorPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/qr-space', builder: (context, state) => const QrSpacePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/request', builder: (context, state) => const RequestPage()),
            ],
          ),
        ],
      ),
    ],
  );
});
