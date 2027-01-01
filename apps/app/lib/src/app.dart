import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'settings/app_settings.dart';

class NavigatorApp extends ConsumerStatefulWidget {
  const NavigatorApp({super.key});

  @override
  ConsumerState<NavigatorApp> createState() => _NavigatorAppState();
}

class _NavigatorAppState extends ConsumerState<NavigatorApp> {
  final _sandstorm = SandstormController();
  late bool _showCurtain;

  @override
  void initState() {
    super.initState();
    _showCurtain = ref.read(appPreferencesProvider).graphicsLaunchAnimation;
  }

  @override
  void dispose() {
    _sandstorm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final fx = ref.watch(navFxProvider);
    return MaterialApp.router(
      title: 'The Navigator',
      debugShowCheckedModeBanner: false,
      theme: NavTheme.light(),
      routerConfig: router,
      builder: (context, child) {
        return NavFxScope(
          fx: fx,
          child: SandstormScope(
            controller: _sandstorm,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                if (_showCurtain)
                  LaunchCurtain(
                    onFinished: () {
                      if (mounted) setState(() => _showCurtain = false);
                    },
                  ),
                Positioned.fill(child: SandstormLayer(controller: _sandstorm)),
              ],
            ),
          ),
        );
      },
    );
  }
}
