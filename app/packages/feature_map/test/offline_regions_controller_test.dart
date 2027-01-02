import 'package:feature_map/feature_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

final _bounds = ml.LatLngBounds(
  southwest: const ml.LatLng(10.0, 76.5),
  northeast: const ml.LatLng(10.4, 77.0),
);

class _FakeStore implements OfflineRegionStore {
  _FakeStore({this.listError});

  final Object? listError;
  final downloaded = <String>[];
  final events = <void Function(OfflineRegionEvent)>[];
  final deleted = <int>[];
  var clearAmbientCacheCalls = 0;
  double lastMinZoom = 0;
  double lastMaxZoom = 0;

  @override
  Future<List<OfflineRegionInfo>> listRegions() async {
    if (listError != null) throw listError!;
    return const [OfflineRegionInfo(id: 7, name: 'Saved area')];
  }

  @override
  Future<OfflineRegionStatusInfo> status(int id) async =>
      const OfflineRegionStatusInfo(complete: false, progress: 0.25, sizeBytes: 2048);

  @override
  Future<void> resume(int id) async {}

  @override
  Future<OfflineRegionInfo> download({
    required String name,
    required ml.LatLngBounds bounds,
    required double minZoom,
    required double maxZoom,
    required void Function(OfflineRegionEvent event) onEvent,
  }) async {
    downloaded.add(name);
    lastMinZoom = minZoom;
    lastMaxZoom = maxZoom;
    events.add(onEvent);
    return OfflineRegionInfo(id: 42, name: name);
    // Events are emitted by the test through [events].
  }

  @override
  Future<void> delete(int id) async {
    deleted.add(id);
  }

  @override
  Future<void> clearAmbientCache() async {
    clearAmbientCacheCalls++;
  }
}

ProviderContainer _container(OfflineRegionStore store) {
  final container = ProviderContainer(
    overrides: [offlineRegionStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  // Keep the autoDispose provider alive for the whole test.
  container.listen(offlineRegionsProvider, (_, __) {});
  return container;
}

void main() {
  test('loads stored regions and resumes incomplete ones', () async {
    final store = _FakeStore();
    final container = _container(store);
    await pumpEventQueue();

    final state = container.read(offlineRegionsProvider);
    expect(state.loading, isFalse);
    expect(state.regions, hasLength(1));
    final region = state.regions.single;
    expect(region.id, 7);
    expect(region.name, 'Saved area');
    expect(region.complete, isFalse);
    expect(region.progress, 0.25);
    expect(region.sizeBytes, 2048);
    expect(region.isDownloading, isTrue);
  });

  test('downloads a region, tracks progress and completes', () async {
    final store = _FakeStore(listError: StateError('no platform'))
    ..downloaded.clear();
    // A store whose list fails still allows downloads to be started.
    final container = _container(store);
    await pumpEventQueue();
    expect(container.read(offlineRegionsProvider).regions, isEmpty);
    expect(container.read(offlineRegionsProvider).error, isNotNull);

    await container.read(offlineRegionsProvider.notifier).downloadRegion(
          name: '  Coorg ride ',
          bounds: _bounds,
        );

    expect(store.downloaded, ['Coorg ride']);
    expect(store.lastMinZoom, 4);
    expect(store.lastMaxZoom, 13); // 0.5 degree span

    final downloading = container.read(offlineRegionsProvider).regions.single;
    expect(downloading.id, 42);
    expect(downloading.name, 'Coorg ride');
    expect(downloading.isDownloading, isTrue);

    store.events.single(const OfflineProgress(progress: 0.5, sizeBytes: 4096));
    final halfway = container.read(offlineRegionsProvider).regions.single;
    expect(halfway.progress, 0.5);
    expect(halfway.sizeBytes, 4096);
    expect(halfway.complete, isFalse);

    store.events.single(const OfflineSuccess());
    final done = container.read(offlineRegionsProvider).regions.single;
    expect(done.complete, isTrue);
    expect(done.progress, 1);
    expect(done.isDownloading, isFalse);
  });

  test('marks a download as failed with a readable reason', () async {
    final store = _FakeStore();
    final container = _container(store);
    await pumpEventQueue();

    await container.read(offlineRegionsProvider.notifier).downloadRegion(
          name: '',
          bounds: _bounds,
        );
    expect(store.downloaded, ['Offline area']);
    store.events.single(const OfflineFailure('TILE_COUNT_LIMIT_EXCEEDED'));

    final region = container.read(offlineRegionsProvider).regions.first;
    expect(region.failed, isTrue);
    expect(region.message, 'Area too large to download');
  });

  test('deletes a region and clears the ambient cache', () async {
    final store = _FakeStore();
    final container = _container(store);
    await pumpEventQueue();

    await container.read(offlineRegionsProvider.notifier).deleteRegion(7);

    expect(store.deleted, [7]);
    expect(store.clearAmbientCacheCalls, 1);
    expect(container.read(offlineRegionsProvider).regions, isEmpty);
  });
}
