import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../map_style.dart';

class OfflineRegionInfo {
  const OfflineRegionInfo({required this.id, required this.name});

  final int id;
  final String name;
}

class OfflineRegionStatusInfo {
  const OfflineRegionStatusInfo({
    required this.complete,
    required this.progress,
    required this.sizeBytes,
  });

  final bool complete;

  /// 0..1
  final double progress;
  final int sizeBytes;
}

sealed class OfflineRegionEvent {
  const OfflineRegionEvent();
}

class OfflineProgress extends OfflineRegionEvent {
  const OfflineProgress({required this.progress, required this.sizeBytes});

  final double progress;
  final int sizeBytes;
}

class OfflineSuccess extends OfflineRegionEvent {
  const OfflineSuccess();
}

class OfflineFailure extends OfflineRegionEvent {
  const OfflineFailure(this.code);

  final String code;
}

/// Thin seam over MapLibre's global offline API so the download controller can
/// be tested without the native platform.
abstract class OfflineRegionStore {
  Future<List<OfflineRegionInfo>> listRegions();
  Future<OfflineRegionStatusInfo> status(int id);
  Future<void> resume(int id);
  Future<OfflineRegionInfo> download({
    required String name,
    required ml.LatLngBounds bounds,
    required double minZoom,
    required double maxZoom,
    required void Function(OfflineRegionEvent event) onEvent,
  });
  Future<void> delete(int id);
  Future<void> clearAmbientCache();
}

class MapLibreOfflineRegionStore implements OfflineRegionStore {
  const MapLibreOfflineRegionStore();

  @override
  Future<List<OfflineRegionInfo>> listRegions() async {
    final regions = await ml.getListOfRegions();
    return [
      for (final region in regions)
        OfflineRegionInfo(
          id: region.id,
          name: (region.metadata['name'] as String?) ?? 'Offline area',
        ),
    ];
  }

  @override
  Future<OfflineRegionStatusInfo> status(int id) async {
    final status = await ml.getOfflineRegionStatus(id);
    return OfflineRegionStatusInfo(
      complete: status.isComplete,
      progress: status.downloadProgress.clamp(0.0, 1.0),
      sizeBytes: status.completedResourceSize,
    );
  }

  @override
  Future<void> resume(int id) => ml.resumeOfflineRegionDownload(id);

  @override
  Future<OfflineRegionInfo> download({
    required String name,
    required ml.LatLngBounds bounds,
    required double minZoom,
    required double maxZoom,
    required void Function(OfflineRegionEvent event) onEvent,
  }) async {
    final region = await ml.downloadOfflineRegion(
      ml.OfflineRegionDefinition(
        bounds: bounds,
        mapStyleUrl: kParchmentStyleUrl,
        minZoom: minZoom,
        maxZoom: maxZoom,
      ),
      metadata: {
        'name': name,
        'createdAt': DateTime.now().toIso8601String(),
      },
      onEvent: (event) {
        switch (event) {
          case ml.InProgress():
            onEvent(
              OfflineProgress(
                progress: event.progress.clamp(0.0, 1.0),
                sizeBytes: event.completedResourceSize,
              ),
            );
          case ml.Success():
            onEvent(const OfflineSuccess());
          case ml.Error():
            onEvent(OfflineFailure(event.cause.code));
        }
      },
    );
    return OfflineRegionInfo(id: region.id, name: name);
  }

  @override
  Future<void> delete(int id) => ml.deleteOfflineRegion(id);

  @override
  Future<void> clearAmbientCache() => ml.clearAmbientCache();
}
