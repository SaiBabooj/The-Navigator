import 'dart:async';

import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'settings/app_settings.dart';
import 'update/update_dialog.dart';
import 'update/update_service.dart';

class NavigatorApp extends ConsumerStatefulWidget {
  const NavigatorApp({super.key});

  @override
  ConsumerState<NavigatorApp> createState() => _NavigatorAppState();
}

class _NavigatorAppState extends ConsumerState<NavigatorApp> {
  static const _systemChannel = MethodChannel('thenavigator/system');

  final _sandstorm = SandstormController();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late bool _showCurtain;
  bool _updateCheckStarted = false;

  @override
  void initState() {
    super.initState();
    _showCurtain = ref.read(appPreferencesProvider).graphicsLaunchAnimation;
    _systemChannel.setMethodCallHandler(_onSystemCall);
    if (!_showCurtain) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_maybePromptForUpdate());
      });
    }
  }

  @override
  void dispose() {
    _systemChannel.setMethodCallHandler(null);
    _sandstorm.dispose();
    super.dispose();
  }

  Future<Object?> _onSystemCall(MethodCall call) async {
    if (call.method == 'updateFailed') {
      _showSnack('Update download failed — try again later.');
    }
    return null;
  }

  void _showSnack(String message) {
    final messenger = _messengerKey.currentState;
    if (messenger == null || !mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _maybePromptForUpdate() async {
    if (_updateCheckStarted || !mounted) return;
    _updateCheckStarted = true;
    final prefs = ref.read(appPreferencesProvider);
    final service = ref.read(updateServiceProvider);
    final info = await service.checkForUpdate(
      currentVersionCode: appVersionCode,
    );
    if (info == null || !mounted) return;
    if (info.versionCode <= prefs.dismissedUpdateCode) return;
    final navContext = ref.read(rootNavigatorKeyProvider).currentContext;
    if (navContext == null || !navContext.mounted) return;
    final wantsUpdate = await showUpdateDialog(navContext, info: info);
    if (!mounted) return;
    if (wantsUpdate == true) {
      await _installUpdate(info);
    } else if (wantsUpdate == false) {
      await prefs.setDismissedUpdateCode(info.versionCode);
    }
  }

  Future<void> _installUpdate(UpdateInfo info) async {
    final status = await ref.read(updateServiceProvider).install(info);
    if (!mounted) return;
    switch (status) {
      case 'started':
        _showSnack(
          'Downloading update — the installer opens when it finishes.',
        );
      case 'needs_permission':
        _showSnack(
          'Allow installs from The Navigator on the screen that opened — '
          'the update continues automatically.',
        );
      case 'unavailable':
        _showSnack('Updates are not available on this build.');
      default:
        _showSnack('Could not start the update — try again later.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final fx = ref.watch(navFxProvider);
    return MaterialApp.router(
      title: 'The Navigator',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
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
                      unawaited(_maybePromptForUpdate());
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
