import 'package:core_services/core_services.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

ProviderContainer _makeContainer(
  FakeRideRoomService service,
  FakeLocationTracker tracker,
) {
  final container = ProviderContainer(
    overrides: [
      rideRoomServiceProvider.overrideWithValue(service),
      locationTrackerProvider.overrideWithValue(tracker),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('createRoom rejects an empty room name', () async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: '   ', riderName: 'Arjun');

    final state = container.read(rideSessionProvider);
    expect(state.error, 'Give your room a name first');
    expect(state.inRoom, isFalse);
    expect(service.createCalls, 0);
  });

  test('joinRoom rejects a code that is not 6 characters', () async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .joinRoom(code: 'AB', riderName: 'Meera');

    expect(
      container.read(rideSessionProvider).error,
      'Enter the 6-character room code',
    );
    expect(service.joinCalls, 0);
  });

  test('host creates a room, streams riders and publishes GPS fixes', () async {
    final service = FakeRideRoomService(
      initialRiders: const [
        Rider(userId: 'user-1', displayName: 'Arjun', role: 'host'),
        Rider(userId: 'user-2', displayName: 'Meera', role: 'rider'),
      ],
    );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: ' Sunday coastal run ', riderName: 'Arjun');
    await pumpEventQueue();

    var state = container.read(rideSessionProvider);
    expect(state.inRoom, isTrue);
    expect(state.isHost, isTrue);
    expect(state.room!.name, 'Sunday coastal run');
    expect(state.myUserId, 'user-1');
    expect(state.locationAccess, LocationAccess.granted);
    expect(state.riders.map((r) => r.displayName), ['Arjun', 'Meera']);

    tracker.emitFix(const LocationFix(latitude: 10.0, longitude: 76.3));
    await pumpEventQueue();

    state = container.read(rideSessionProvider);
    expect(state.myFix!.latitude, 10.0);
    expect(state.myFix!.longitude, 76.3);
    expect(service.published, hasLength(1));
    expect(service.published.first.latitude, 10.0);
  });

  test('rider joins with lowercase code and is not the host', () async {
    final service = FakeRideRoomService(
      userId: 'user-2',
      room: testRoom(hostId: 'host-9'),
    );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .joinRoom(code: ' abc234 ', riderName: 'Meera');
    await pumpEventQueue();

    final state = container.read(rideSessionProvider);
    expect(service.lastJoinCode, 'ABC234');
    expect(state.inRoom, isTrue);
    expect(state.isHost, isFalse);
    expect(state.myUserId, 'user-2');
  });

  test('roster stream updates refresh riders and locations', () async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Run', riderName: 'Arjun');
    await pumpEventQueue();

    service.emitRiders([
      const Rider(userId: 'user-1', displayName: 'Arjun', role: 'host'),
      Rider(
        userId: 'user-2',
        displayName: 'Meera',
        role: 'rider',
        location: RiderLocation(
          latitude: 10.05,
          longitude: 76.3,
          updatedAt: DateTime(2026, 12, 31, 9),
        ),
      ),
    ]);
    await pumpEventQueue();

    final riders = container.read(rideSessionProvider).riders;
    expect(riders, hasLength(2));
    expect(riders.last.displayName, 'Meera');
    expect(riders.last.location!.latitude, 10.05);
  });

  test('rider sees a notice when the host ends the ride', () async {
    final service = FakeRideRoomService(
      userId: 'user-2',
      room: testRoom(hostId: 'host-9'),
      initialRiders: const [
        Rider(userId: 'host-9', displayName: 'Arjun', role: 'host'),
        Rider(userId: 'user-2', displayName: 'Meera', role: 'rider'),
      ],
    );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .joinRoom(code: 'ABC234', riderName: 'Meera');
    await pumpEventQueue();

    service.emitRoom(testRoom(hostId: 'host-9', status: 'ended'));
    await pumpEventQueue();

    final state = container.read(rideSessionProvider);
    expect(state.inRoom, isFalse);
    expect(state.notice, 'The host ended the ride');
    expect(service.leftRooms, contains('room-1'));
  });

  test('leaveRoom returns to a clean lobby state', () async {
    final service = FakeRideRoomService(
      userId: 'user-2',
      room: testRoom(hostId: 'host-9'),
    );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .joinRoom(code: 'ABC234', riderName: 'Meera');
    await pumpEventQueue();

    await container.read(rideSessionProvider.notifier).leaveRoom();

    final state = container.read(rideSessionProvider);
    expect(state.inRoom, isFalse);
    expect(state.error, isNull);
    expect(state.notice, isNull);
    expect(state.room, isNull);
    expect(service.leftRooms, ['room-1']);
  });

  test('host endRoom ends the room and confirms with a notice', () async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Run', riderName: 'Arjun');
    await pumpEventQueue();

    await container.read(rideSessionProvider.notifier).endRoom();

    final state = container.read(rideSessionProvider);
    expect(service.endedRooms, ['room-1']);
    expect(state.inRoom, isFalse);
    expect(state.notice, 'Ride ended — your riders were told');
  });

  test('denied GPS blocks publishing until access is granted', () async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker(access: LocationAccess.denied);
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Run', riderName: 'Arjun');
    await pumpEventQueue();

    expect(
      container.read(rideSessionProvider).locationAccess,
      LocationAccess.denied,
    );
    tracker.emitFix(const LocationFix(latitude: 10.0, longitude: 76.3));
    await pumpEventQueue();
    expect(service.published, isEmpty);

    tracker.access = LocationAccess.granted;
    await container.read(rideSessionProvider.notifier).enableLocation();
    await pumpEventQueue();
    expect(
      container.read(rideSessionProvider).locationAccess,
      LocationAccess.granted,
    );

    tracker.emitFix(const LocationFix(latitude: 10.1, longitude: 76.4));
    await pumpEventQueue();
    expect(service.published, hasLength(1));
    expect(service.published.first.latitude, 10.1);
  });

  test('permanently denied GPS opens system settings', () async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker(access: LocationAccess.deniedForever);
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Run', riderName: 'Arjun');
    await pumpEventQueue();

    await container.read(rideSessionProvider.notifier).enableLocation();

    expect(tracker.openSettingsCalls, 1);
    expect(
      container.read(rideSessionProvider).locationAccess,
      LocationAccess.deniedForever,
    );
  });

  test('service errors surface without entering a room', () async {
    final service = FakeRideRoomService()
      ..createError = const RideRoomException(
        'No active ride found for that code',
      );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = _makeContainer(service, tracker);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Run', riderName: 'Arjun');

    final state = container.read(rideSessionProvider);
    expect(state.busy, isFalse);
    expect(state.inRoom, isFalse);
    expect(state.error, 'No active ride found for that code');
  });
  test('hosting then leaving writes a completed ride to the logbook', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPreferences.load();
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = ProviderContainer(
      overrides: [
        rideRoomServiceProvider.overrideWithValue(service),
        locationTrackerProvider.overrideWithValue(tracker),
        appPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Dune run', riderName: 'Arjun');
    await pumpEventQueue();

    var history = prefs.rideHistory;
    expect(history, hasLength(1));
    expect(history.first.code, 'ABC234');
    expect(history.first.roomName, 'Sunday coastal run');
    expect(history.first.role, 'host');
    expect(history.first.endedAt, isNull);

    await container.read(rideSessionProvider.notifier).leaveRoom();
    await pumpEventQueue();

    history = prefs.rideHistory;
    expect(history, hasLength(1));
    expect(history.first.endedAt, isNotNull);
  });

  test('joining records the ride as a rider and new rides come first',
      () async {
    SharedPreferences.setMockInitialValues({
      'ride_history_v1': [
        RideHistoryEntry(
          code: 'OLD111',
          roomName: 'Old hills',
          role: 'host',
          startedAt: DateTime(2026, 12, 30, 8),
          endedAt: DateTime(2026, 12, 30, 9),
        ).encode(),
      ],
    });
    final prefs = await AppPreferences.load();
    final service = FakeRideRoomService(userId: 'user-2');
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = ProviderContainer(
      overrides: [
        rideRoomServiceProvider.overrideWithValue(service),
        locationTrackerProvider.overrideWithValue(tracker),
        appPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(rideSessionProvider.notifier)
        .joinRoom(code: 'abc234', riderName: 'Meera');
    await pumpEventQueue();

    final history = prefs.rideHistory;
    expect(history, hasLength(2));
    expect(history.first.code, 'ABC234');
    expect(history.first.role, 'rider');
    expect(history.last.code, 'OLD111');
  });
}
