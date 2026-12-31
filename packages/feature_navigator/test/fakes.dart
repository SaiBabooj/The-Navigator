import 'dart:async';

import 'package:feature_navigator/feature_navigator.dart';

RideRoom testRoom({
  String hostId = 'user-1',
  String hostName = 'Arjun',
  String status = 'active',
}) {
  return RideRoom(
    id: 'room-1',
    code: 'ABC234',
    name: 'Sunday coastal run',
    hostId: hostId,
    hostName: hostName,
    status: status,
    createdAt: DateTime(2026, 12, 31),
  );
}

class FakeRideRoomService implements RideRoomService {
  FakeRideRoomService({
    this.userId = 'user-1',
    RideRoom? room,
    this.initialRiders = const [],
  }) : room = room ?? _defaultRoom;

  static final _defaultRoom = testRoom();

  final String userId;
  final RideRoom room;
  final List<Rider> initialRiders;

  final published = <LocationFix>[];
  final leftRooms = <String>[];
  final endedRooms = <String>[];
  int createCalls = 0;
  int joinCalls = 0;
  String? lastJoinCode;
  RideRoomException? createError;

  final _ridersController = StreamController<List<Rider>>.broadcast();
  final _roomController = StreamController<RideRoom>.broadcast();

  void emitRiders(List<Rider> riders) => _ridersController.add(riders);
  void emitRoom(RideRoom room) => _roomController.add(room);

  Future<void> close() async {
    await _ridersController.close();
    await _roomController.close();
  }

  @override
  Future<String> ensureSignedIn() async => userId;

  @override
  Future<RideRoom> createRoom({
    required String name,
    required String hostName,
  }) async {
    createCalls++;
    if (createError != null) throw createError!;
    return room;
  }

  @override
  Future<RideRoom> joinByCode({
    required String code,
    required String displayName,
  }) async {
    joinCalls++;
    lastJoinCode = code;
    return room;
  }

  @override
  Stream<List<Rider>> watchRiders(String roomId) {
    late final StreamController<List<Rider>> controller;
    StreamSubscription<List<Rider>>? sub;
    controller = StreamController<List<Rider>>(
      onListen: () {
        controller.add(initialRiders);
        sub = _ridersController.stream.listen(controller.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  @override
  Stream<RideRoom> watchRoom(String roomId) {
    late final StreamController<RideRoom> controller;
    StreamSubscription<RideRoom>? sub;
    controller = StreamController<RideRoom>(
      onListen: () {
        controller.add(room);
        sub = _roomController.stream.listen(controller.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> publishLocation({
    required String roomId,
    required LocationFix fix,
  }) async {
    published.add(fix);
  }

  @override
  Future<void> leaveRoom(String roomId) async {
    leftRooms.add(roomId);
  }

  @override
  Future<void> endRoom(String roomId) async {
    endedRooms.add(roomId);
  }
}

class FakeLocationTracker implements LocationTracker {
  FakeLocationTracker({this.access = LocationAccess.granted});

  LocationAccess access;
  int openSettingsCalls = 0;
  final _controller = StreamController<LocationFix>.broadcast();

  void emitFix(LocationFix fix) => _controller.add(fix);

  Future<void> close() => _controller.close();

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Stream<LocationFix> positions() => _controller.stream;

  @override
  Future<void> openSettings() async {
    openSettingsCalls++;
  }
}
