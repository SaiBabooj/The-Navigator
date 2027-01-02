import 'package:flutter/services.dart';

enum AppPermission { location, camera }

enum PermissionState { granted, denied, unknown }

/// Thin bridge to Android's runtime permission APIs and app settings screen.
class SystemPermissions {
  const SystemPermissions._();

  static const _channel = MethodChannel('thenavigator/system');

  static Future<PermissionState> status(AppPermission permission) =>
      _invoke('permissionStatus', permission);

  static Future<PermissionState> request(AppPermission permission) =>
      _invoke('requestPermission', permission);

  static Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<bool>('openAppSettings');
    } on MissingPluginException {
      // No native side (e.g. widget tests) — nothing to open.
    } on PlatformException {
      // Ignore; the system settings screen may be unavailable.
    }
  }

  static Future<PermissionState> _invoke(
    String method,
    AppPermission permission,
  ) async {
    try {
      final result = await _channel.invokeMethod<String>(
        method,
        {'permission': permission.name},
      );
      return result == 'granted'
          ? PermissionState.granted
          : PermissionState.denied;
    } on MissingPluginException {
      return PermissionState.unknown;
    } on PlatformException {
      return PermissionState.unknown;
    }
  }
}
