import 'dart:async';

import 'package:core_services/core_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ride_room.dart';
import '../models/rider.dart';
import '../services/location_tracker.dart';
import '../services/ride_room_service.dart';
import 'navigator_providers.dart';

class RideSessionState {
  const RideSessionState({
    this.room,
    this.riders = const [],
    this.myUserId,
    this.busy = false,
    this.error,
    this.notice,
    this.myFix,
    this.locationAccess,
  });

  final RideRoom? room;
  final List<Rider> riders;
  final String? myUserId;
  final bool busy;

  /// Lobby / action error shown inline.
  final String? error;

  /// One-off message after leaving or when the host ends the ride.
  final String? notice;
  final LocationFix? myFix;
  final LocationAccess? locationAccess;

  bool get inRoom => room != null;
  bool get isHost => room != null && room!.hostId == myUserId;
}

class RideSessionController extends StateNotifier<RideSessionState> {
  RideSessionController(this._ref) : super(const RideSessionState());

  final Ref _ref;
  StreamSubscription<List<Rider>>? _ridersSub;
  StreamSubscription<RideRoom>? _roomSub;
  StreamSubscription<LocationFix>? _fixSub;
  DateTime? _lastPublish;
  bool _leaving = false;

  RideRoomService get _service => _ref.read(rideRoomServiceProvider);
  LocationTracker get _tracker => _ref.read(locationTrackerProvider);

  RideSessionState _copy({
    RideRoom? room,
    List<Rider>? riders,
    String? myUserId,
    bool? busy,
    String? error,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
    LocationFix? myFix,
    LocationAccess? locationAccess,
  }) {
    return RideSessionState(
      room: room ?? state.room,
      riders: riders ?? state.riders,
      myUserId: myUserId ?? state.myUserId,
      busy: busy ?? state.busy,
      error: clearError ? null : (error ?? state.error),
      notice: clearNotice ? null : (notice ?? state.notice),
      myFix: myFix ?? state.myFix,
      locationAccess: locationAccess ?? state.locationAccess,
    );
  }

  void clearError() {
    if (state.error != null) state = _copy(clearError: true);
  }

  void clearNotice() {
    if (state.notice != null) state = _copy(clearNotice: true);
  }

  Future<void> createRoom({
    required String roomName,
    required String riderName,
  }) async {
    if (state.busy) return;
    final name = roomName.trim();
    if (name.isEmpty) {
      state = _copy(error: 'Give your room a name first');
      return;
    }
    final rider = _cleanRiderName(riderName);
    state = _copy(busy: true, clearError: true, clearNotice: true);
    try {
      final service = _service;
      final room = await service.createRoom(name: name, hostName: rider);
      final userId = await service.ensureSignedIn();
      if (!mounted) return;
      await _enterRoom(service, room, userId);
    } on RideRoomException catch (e) {
      if (!mounted) return;
      state = _copy(busy: false, error: e.message);
    } catch (_) {
      if (!mounted) return;
      state = _copy(
        busy: false,
        error: 'Could not reach the ride server — check your connection',
      );
    }
  }

  Future<void> joinRoom({
    required String code,
    required String riderName,
  }) async {
    if (state.busy) return;
    final cleaned = code.trim().toUpperCase();
    if (cleaned.length != 6) {
      state = _copy(error: 'Enter the 6-character room code');
      return;
    }
    final rider = _cleanRiderName(riderName);
    state = _copy(busy: true, clearError: true, clearNotice: true);
    try {
      final service = _service;
      final room = await service.joinByCode(code: cleaned, displayName: rider);
      final userId = await service.ensureSignedIn();
      if (!mounted) return;
      await _enterRoom(service, room, userId);
    } on RideRoomException catch (e) {
      if (!mounted) return;
      state = _copy(busy: false, error: e.message);
    } catch (_) {
      if (!mounted) return;
      state = _copy(
        busy: false,
        error: 'Could not reach the ride server — check your connection',
      );
    }
  }

  Future<void> _enterRoom(
    RideRoomService service,
    RideRoom room,
    String userId,
  ) async {
    _disposeStreams();
    _leaving = false;
    _recordRideStarted(room, isHost: room.hostId == userId);
    state = RideSessionState(room: room, myUserId: userId);

    _ridersSub = service.watchRiders(room.id).listen(
      (riders) {
        if (!mounted || state.room?.id != room.id) return;
        state = _copy(riders: riders);
      },
      onError: (_) {},
    );
    _roomSub = service.watchRoom(room.id).listen(
      (updated) {
        if (!mounted || state.room?.id != updated.id) return;
        if (!updated.isActive && !_leaving) {
          unawaited(_handleRoomEnded(service, room.id));
        }
      },
      onError: (_) {},
    );
    await _startLocation(service, room.id);
  }

  Future<void> _startLocation(RideRoomService service, String roomId) async {
    final tracker = _tracker;
    final access = await tracker.ensureAccess();
    if (!mounted || state.room?.id != roomId) return;
    state = _copy(locationAccess: access);
    if (access != LocationAccess.granted) return;
    _listenToFixes(tracker, service, roomId);
  }

  void _listenToFixes(
    LocationTracker tracker,
    RideRoomService service,
    String roomId,
  ) {
    _fixSub?.cancel();
    _lastPublish = null;
    _fixSub = tracker.positions().listen(
      (fix) {
        if (!mounted || state.room?.id != roomId) return;
        state = _copy(myFix: fix);
        final now = DateTime.now();
        final last = _lastPublish;
        if (last != null && now.difference(last) < const Duration(seconds: 2)) {
          return;
        }
        _lastPublish = now;
        unawaited(service.publishLocation(roomId: roomId, fix: fix));
      },
      onError: (_) {},
    );
  }

  /// Retries GPS access from the HUD banner; opens system settings when the
  /// permission was permanently denied.
  Future<void> enableLocation() async {
    final room = state.room;
    if (room == null) return;
    final tracker = _tracker;
    final access = await tracker.ensureAccess();
    if (!mounted || state.room?.id != room.id) return;
    state = _copy(locationAccess: access);
    if (access == LocationAccess.granted) {
      _listenToFixes(tracker, _service, room.id);
    } else if (access == LocationAccess.deniedForever) {
      await tracker.openSettings();
    }
  }

  Future<void> leaveRoom() async {
    final room = state.room;
    if (room == null || state.busy) return;
    _leaving = true;
    state = _copy(busy: true, clearError: true);
    final service = _service;
    _disposeStreams();
    try {
      await service.leaveRoom(room.id);
    } on RideRoomException catch (e) {
      if (!mounted) return;
      _leaving = false;
      state = _copy(busy: false, error: e.message);
      return;
    } catch (_) {
      // Local exit still succeeds even when the network is down.
    }
    if (!mounted) return;
    _leaving = false;
    _recordRideEnded(room.code, riders: state.riders.length);
    state = const RideSessionState();
  }

  Future<void> endRoom() async {
    final room = state.room;
    if (room == null || state.busy) return;
    _leaving = true;
    state = _copy(busy: true, clearError: true);
    final service = _service;
    try {
      await service.endRoom(room.id);
    } on RideRoomException catch (e) {
      if (!mounted) return;
      _leaving = false;
      state = _copy(busy: false, error: e.message);
      return;
    } catch (_) {
      if (!mounted) return;
      _leaving = false;
      state = _copy(
        busy: false,
        error: 'Could not reach the ride server — check your connection',
      );
      return;
    }
    _disposeStreams();
    if (!mounted) return;
    _leaving = false;
    _recordRideEnded(room.code, riders: state.riders.length);
    state =
        const RideSessionState(notice: 'Ride ended — your riders were told');
  }

  Future<void> _handleRoomEnded(RideRoomService service, String roomId) async {
    _disposeStreams();
    if (!mounted) return;
    final code = state.room?.code;
    if (code != null) _recordRideEnded(code, riders: state.riders.length);
    state = const RideSessionState(notice: 'The host ended the ride');
    unawaited(_silent(service.leaveRoom(roomId)));
  }

  /// Best-effort local logbook writes so the Home page and Settings history
  /// reflect real rides. Safe when preferences aren't provided (unit tests).
  void _recordRideStarted(RideRoom room, {required bool isHost}) {
    try {
      final prefs = _ref.read(appPreferencesProvider);
      unawaited(
        prefs.recordRideStarted(
          RideHistoryEntry(
            code: room.code,
            roomName: room.name,
            role: isHost ? 'host' : 'rider',
            startedAt: DateTime.now(),
          ),
        ),
      );
    } catch (_) {}
  }

  void _recordRideEnded(String code, {int? riders}) {
    try {
      final prefs = _ref.read(appPreferencesProvider);
      unawaited(prefs.recordRideEnded(code: code, riders: riders));
    } catch (_) {}
  }

  Future<void> _silent(Future<void> future) async {
    try {
      await future;
    } catch (_) {}
  }

  void _disposeStreams() {
    unawaited(_ridersSub?.cancel());
    unawaited(_roomSub?.cancel());
    unawaited(_fixSub?.cancel());
    _ridersSub = null;
    _roomSub = null;
    _fixSub = null;
    _lastPublish = null;
  }

  String _cleanRiderName(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? 'Rider' : trimmed;
  }

  @override
  void dispose() {
    unawaited(_ridersSub?.cancel());
    unawaited(_roomSub?.cancel());
    unawaited(_fixSub?.cancel());
    super.dispose();
  }
}

final rideSessionProvider =
    StateNotifierProvider<RideSessionController, RideSessionState>(
  RideSessionController.new,
);
