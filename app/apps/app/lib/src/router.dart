import 'package:feature_map/feature_map.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:feature_request/feature_request.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'home/home_page.dart';
import 'join/join_page.dart';
import 'onboarding/onboarding_page.dart';
import 'providers.dart';
import 'settings/settings_page.dart';
import 'shell/home_shell.dart';
import 'start/start_page.dart';

/// Maps `thenavigator://join/ABC123` deep links onto the in-app join route.
String? rideInviteRedirect(Uri uri) {
  if (uri.scheme != kJoinLinkScheme) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (uri.host == kJoinLinkHost) {
    final code = segments.isNotEmpty ? segments.last : null;
    return code == null ? null : '/join/$code';
  }
  if (uri.host.isEmpty &&
      segments.length == 2 &&
      segments.first == kJoinLinkHost) {
    return '/join/${segments.last}';
  }
  return null;
}

final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(debugLabel: 'root'),
);

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(appPreferencesProvider);
  return GoRouter(
    navigatorKey: ref.watch(rootNavigatorKeyProvider),
    initialLocation: preferences.hasSeenOnboarding ? '/home' : '/onboarding',
    redirect: (context, state) => rideInviteRedirect(state.uri),
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/start',
        builder: (context, state) => const StartPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/join/:code',
        builder: (context, state) =>
            JoinPage(code: state.pathParameters['code']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => MapPage(
                  onBrandTap: () => context.push('/start'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/navigator',
                builder: (context, state) => const NavigatorPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/qr-space',
                builder: (context, state) => QrSpacePage(
                  onJoinCode: (code) => context.push('/join/$code'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/request',
                builder: (context, state) => const RequestPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
