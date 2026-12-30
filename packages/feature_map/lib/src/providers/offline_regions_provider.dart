import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../services/offline_region_store.dart';

class OfflineRegionEntry {
  const OfflineRegionEntry({
    required this.id,
    required this.name,
    required this.progress,
    required this.sizeBytes,
    required this.complete,
    required this.failed,
    this.message,
  });

  /// Native region id, or -1 while the region is still being created.
  final int id;
  final String name;

  /// 0..1
  final double progress;
  final int sizeBytes;
  final bool complete;
  final bool failed;
  final String? message;

  bool get isDownloading => !complete && !failed;
}

class OfflineRegionsState {
  const OfflineRegionsState({
    this.loading = true,
    this.regions = const [],
    this.error,
  });

  final bool loading;
  final List<OfflineRegionEntry> regions;
  final String? error;
}

class _RegionTask {
  _RegionTask({required this.id, required this.name});

  int id;
  final String name;
  double progress = 0;
  int sizeBytes = 0;
  bool complete = false;
  bool failed = false;
  String? message;
  bool removed = false;
}

class OfflineRegionsController extends StateNotifier<OfflineRegionsState> {
  OfflineRegionsController(this._store) : super(const OfflineRegionsState()) {
    unawaited(_load());
  }

  final OfflineRegionStore _store;
  final List<_RegionTask> _tasks = [];
  Timer? _pollTimer;

  Future<void> _load() async {
    try {
      final regions = await _store.listRegions();
      if (!mounted) return;
      for (final region in regions) {
        if (_tasks.any((t) => t.id == region.id)) continue;
        final task = _RegionTask(id: region.id, name: region.name);
        try {
          final status = await _store.status(region.id);
          task
            ..progress = status.complete ? 1 : status.progress
            ..sizeBytes = status.sizeBytes
            ..complete = status.complete;
          if (!status.complete) {
            await _store.resume(region.id);
          }
        } on PlatformException {
          // Region is gone or unreadable; keep it listed so it can be removed.
        }
        _tasks.add(task);
      }
      _emit();
    } catch (_) {
      if (!mounted) return;
      state = const OfflineRegionsState(
        loading: false,
        error: 'Offline storage is unavailable on this device',
      );
    }
  }

  Future<void> downloadRegion({
    required String name,
    required ml.LatLngBounds bounds,
  }) async {
    final trimmed = name.trim().isEmpty ? 'Offline area' : name.trim();
    final task = _RegionTask(id: -1, name: trimmed);
    _tasks.insert(0, task);
    _emit();

    try {
      final region = await _store.download(
        name: trimmed,
        bounds: bounds,
        minZoom: 4,
        maxZoom: _maxZoomFor(bounds),
        onEvent: (event) {
          if (task.removed) return;
          switch (event) {
            case OfflineProgress(:final progress, :final sizeBytes):
              task.progress = progress;
              task.sizeBytes = sizeBytes;
            case OfflineSuccess():
              task.progress = 1;
              task.complete = true;
            case OfflineFailure(:final code):
              task.failed = true;
              task.message = _describeError(code);
          }
          _emit();
        },
      );
      if (task.removed) return;
      task.id = region.id;
      _emit();
    } on PlatformException catch (e) {
      if (task.removed) return;
      task.failed = true;
      task.message = _describeError(e.code);
      _emit();
    } catch (_) {
      if (task.removed) return;
      task.failed = true;
      task.message = 'Could not start the download';
      _emit();
    }
  }

  Future<void> deleteRegion(int id) async {
    _RegionTask? found;
    for (final task in _tasks) {
      if (task.id == id) {
        found = task;
        break;
      }
    }
    if (found != null) {
      found.removed = true;
      _tasks.remove(found);
      _emit();
    }
    if (id == -1) return;

    try {
      await _store.delete(id);
    } on PlatformException catch (e) {
      if (e.code != 'REGION_NOT_FOUND' && mounted) {
        state = OfflineRegionsState(
          loading: false,
          regions: state.regions,
          error: 'Could not delete the area (${e.code})',
        );
      }
      return;
    }
    try {
      await _store.clearAmbientCache();
    } catch (_) {}
  }

  void _emit() {
    if (!mounted) return;
    state = OfflineRegionsState(
      loading: false,
      regions: [
        for (final t in _tasks)
          OfflineRegionEntry(
            id: t.id,
            name: t.name,
            progress: t.progress,
            sizeBytes: t.sizeBytes,
            complete: t.complete,
            failed: t.failed,
            message: t.message,
          ),
      ],
    );
    _syncPolling();
  }

  void _syncPolling() {
    final hasIncomplete =
        _tasks.any((t) => !t.complete && !t.failed && t.id != -1);
    if (hasIncomplete && _pollTimer == null) {
      _pollTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => unawaited(_refreshStatuses()),
      );
    } else if (!hasIncomplete && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _refreshStatuses() async {
    var changed = false;
    for (final task in List.of(_tasks)) {
      if (task.removed || task.complete || task.failed || task.id == -1) continue;
      try {
        final status = await _store.status(task.id);
        if (task.removed) continue;
        final progress = status.complete ? 1.0 : status.progress;
        if (progress != task.progress ||
            status.sizeBytes != task.sizeBytes ||
            status.complete != task.complete) {
          changed = true;
        }
        task
          ..progress = progress
          ..sizeBytes = status.sizeBytes
          ..complete = status.complete;
      } on PlatformException {
        // Region was removed outside the app.
      }
    }
    if (changed) _emit();
  }

  static double _maxZoomFor(ml.LatLngBounds bounds) {
    final latSpan =
        (bounds.northeast.latitude - bounds.southwest.latitude).abs();
    final lngSpan =
        (bounds.northeast.longitude - bounds.southwest.longitude).abs();
    final span = latSpan > lngSpan ? latSpan : lngSpan;
    if (span > 10) return 8;
    if (span > 4) return 10;
    if (span > 1.5) return 11;
    if (span > 0.5) return 12;
    if (span > 0.15) return 13;
    return 14;
  }

  static String _describeError(String code) => switch (code) {
        'REGION_DELETED' => 'Download cancelled',
        'TILE_COUNT_LIMIT_EXCEEDED' => 'Area too large to download',
        'REGION_REPLACED' => 'Replaced by a newer download of this area',
        'DATABASE_RESET' => 'Offline storage was reset',
        'INVALID_REGION_DEFINITION' => 'This area could not be downloaded',
        _ => 'Download failed ($code)',
      };

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}

final offlineRegionStoreProvider = Provider<OfflineRegionStore>(
  (ref) => const MapLibreOfflineRegionStore(),
);

final offlineRegionsProvider = StateNotifierProvider.autoDispose<
    OfflineRegionsController, OfflineRegionsState>(
  (ref) => OfflineRegionsController(ref.watch(offlineRegionStoreProvider)),
);
