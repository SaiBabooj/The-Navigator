import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Release version baked in at build time by `tool/build_release.sh`.
const appVersionName = String.fromEnvironment(
  'APP_VERSION_NAME',
  defaultValue: '0.1.0',
);
const appVersionCode = int.fromEnvironment(
  'APP_VERSION_CODE',
  defaultValue: 1,
);

/// Stable manifest URL on GitHub raw; overridable at build time for tests.
const kUpdateManifestUrl = String.fromEnvironment(
  'UPDATE_MANIFEST_URL',
  defaultValue:
      'https://raw.githubusercontent.com/SaiBabooj/The-Navigator/main/update/latest.json',
);

class UpdateInfo {
  const UpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.notes,
    required this.publishedAt,
  });

  final String versionName;
  final int versionCode;
  final String apkUrl;
  final String notes;
  final String publishedAt;

  static UpdateInfo? tryParse(Object? decoded) {
    if (decoded is! Map) return null;
    final versionName = decoded['versionName'];
    final versionCode = decoded['versionCode'];
    final apkUrl = decoded['apkUrl'];
    if (versionName is! String || versionName.trim().isEmpty) return null;
    if (versionCode is! int || versionCode <= 0) return null;
    if (apkUrl is! String || !apkUrl.startsWith('https://')) return null;
    final notes = decoded['notes'];
    final publishedAt = decoded['publishedAt'];
    return UpdateInfo(
      versionName: versionName.trim(),
      versionCode: versionCode,
      apkUrl: apkUrl,
      notes: notes is String ? notes : '',
      publishedAt: publishedAt is String ? publishedAt : '',
    );
  }
}

typedef JsonFetcher = Future<Object?> Function(String url);

abstract class UpdateService {
  /// Returns the available release when it is newer than [currentVersionCode],
  /// otherwise `null`. Never throws: a failed check is simply "no update".
  Future<UpdateInfo?> checkForUpdate({required int currentVersionCode});

  /// Starts downloading and installing [info] via the native layer.
  /// Returns `started`, `needs_permission`, `failed` or `unavailable`.
  Future<String> install(UpdateInfo info);
}

class HttpUpdateService implements UpdateService {
  HttpUpdateService({
    this.manifestUrl = kUpdateManifestUrl,
    JsonFetcher? fetchJson,
  }) : _fetchJson = fetchJson ?? _fetchManifestJson;

  final String manifestUrl;
  final JsonFetcher _fetchJson;

  static const _channel = MethodChannel('thenavigator/system');

  static Future<Object?> _fetchManifestJson(String url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 4));
      final response = await request.close().timeout(
        const Duration(seconds: 4),
      );
      if (response.statusCode != HttpStatus.ok) return null;
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 4));
      return jsonDecode(body);
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<UpdateInfo?> checkForUpdate({required int currentVersionCode}) async {
    try {
      final decoded = await _fetchJson(manifestUrl);
      final info = UpdateInfo.tryParse(decoded);
      if (info == null || info.versionCode <= currentVersionCode) return null;
      return info;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> install(UpdateInfo info) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'installUpdate',
        {'url': info.apkUrl},
      );
      return result ?? 'failed';
    } on MissingPluginException {
      return 'unavailable';
    } on PlatformException {
      return 'failed';
    }
  }
}

final updateServiceProvider = Provider<UpdateService>(
  (ref) => HttpUpdateService(),
);
