import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Finder _field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );

Future<void> _pumpPage(
  WidgetTester tester, {
  required FakeRideRoomService service,
  required FakeLocationTracker tracker,
  RoomQrBuilder? qrBuilder,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await AppPreferences.load();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(prefs),
        rideRoomServiceProvider.overrideWithValue(service),
        locationTrackerProvider.overrideWithValue(tracker),
        roomQrBuilderProvider.overrideWithValue(qrBuilder),
        roomCanvasBuilderProvider.overrideWithValue(
          (context, {required onMapCreated, required onStyleLoaded}) =>
              const ColoredBox(color: Color(0xFFF4E8C8)),
        ),
      ],
      child: MaterialApp(
        theme: NavTheme.light(),
        home: const Scaffold(body: NavigatorPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lobby validates inputs before calling the service', (
    tester,
  ) async {
    final service = FakeRideRoomService();
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    await _pumpPage(tester, service: service, tracker: tracker);

    expect(find.text('WHO IS RIDING'), findsOneWidget);
    expect(find.text('LEAD A RIDE'), findsOneWidget);
    expect(find.text('JOIN A RIDE'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavButton, 'CREATE ROOM'));
    await tester.pumpAndSettle();
    expect(find.text('Give your room a name first'), findsOneWidget);
    expect(service.createCalls, 0);

    await tester.tap(find.widgetWithText(NavButton, 'JOIN RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the 6-character room code'), findsOneWidget);
    expect(service.joinCalls, 0);
  });

  testWidgets('host creates a room, sees the HUD and ends the ride', (
    tester,
  ) async {
    final service = FakeRideRoomService(
      initialRiders: const [
        Rider(userId: 'user-1', displayName: 'Arjun', role: 'host'),
      ],
    );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    await _pumpPage(tester, service: service, tracker: tracker);

    await tester.enterText(_field('Room name'), 'Sunday coastal run');
    await tester.pump();
    await tester.tap(find.widgetWithText(NavButton, 'CREATE ROOM'));
    await tester.pumpAndSettle();

    expect(service.createCalls, 1);
    expect(find.text('SUNDAY COASTAL RUN'), findsOneWidget);
    expect(find.text('ABC234'), findsOneWidget);
    expect(find.text('Host · Arjun'), findsOneWidget);
    expect(find.text('ON THE ROAD'), findsOneWidget);
    expect(find.text('HOST'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);
    expect(find.widgetWithText(NavButton, 'END RIDE'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavButton, 'END RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('End the ride?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'END RIDE'));
    await tester.pumpAndSettle();

    expect(service.endedRooms, ['room-1']);
    expect(find.text('WHO IS RIDING'), findsOneWidget);
    expect(find.text('Ride ended — your riders were told'), findsOneWidget);
  });

  testWidgets('rider joins, sees the roster and gets live after enabling GPS', (
    tester,
  ) async {
    final service = FakeRideRoomService(
      userId: 'user-2',
      room: testRoom(hostId: 'host-9'),
      initialRiders: const [
        Rider(userId: 'host-9', displayName: 'Arjun', role: 'host'),
        Rider(userId: 'user-2', displayName: 'Meera', role: 'rider'),
      ],
    );
    final tracker = FakeLocationTracker(access: LocationAccess.denied);
    addTearDown(service.close);
    addTearDown(tracker.close);
    await _pumpPage(tester, service: service, tracker: tracker);

    await tester.enterText(_field('Your rider name'), 'Meera');
    await tester.enterText(_field('Room code'), 'abc234');
    await tester.pump();
    await tester.tap(find.widgetWithText(NavButton, 'JOIN RIDE'));
    await tester.pumpAndSettle();

    expect(service.lastJoinCode, 'ABC234');
    expect(find.text('LEAVE RIDE'), findsOneWidget);
    expect(find.text('HOST'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);
    expect(
      find.text('Allow GPS so riders can see you on the map'),
      findsOneWidget,
    );

    await tester.tap(find.text('ENABLE'));
    await tester.pumpAndSettle();
    expect(
      find.text('Allow GPS so riders can see you on the map'),
      findsOneWidget,
    );

    tracker.access = LocationAccess.granted;
    await tester.tap(find.text('ENABLE'));
    await tester.pumpAndSettle();
    expect(
      find.text('Allow GPS so riders can see you on the map'),
      findsNothing,
    );

    tracker.emitFix(const LocationFix(latitude: 9.97, longitude: 76.28));
    service.emitRiders([
      Rider(
        userId: 'host-9',
        displayName: 'Arjun',
        role: 'host',
        location: RiderLocation(
          latitude: 9.97,
          longitude: 76.28,
          updatedAt: DateTime(2026, 12, 31, 9, 30),
        ),
      ),
      const Rider(userId: 'user-2', displayName: 'Meera', role: 'rider'),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Sharing live position'), findsOneWidget);
    expect(find.text('Host · sharing live'), findsOneWidget);
    expect(find.text('0 m'), findsOneWidget);
    expect(service.published, hasLength(1));
  });

  testWidgets('rider returns to the lobby with a notice when the host ends', (
    tester,
  ) async {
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
    await _pumpPage(tester, service: service, tracker: tracker);

    await tester.enterText(_field('Room code'), 'ABC234');
    await tester.pump();
    await tester.tap(find.widgetWithText(NavButton, 'JOIN RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('ON THE ROAD'), findsOneWidget);

    service.emitRoom(testRoom(hostId: 'host-9', status: 'ended'));
    await tester.pumpAndSettle();

    expect(find.text('WHO IS RIDING'), findsOneWidget);
    expect(find.text('The host ended the ride'), findsOneWidget);
  });

  testWidgets('host opens the join QR sheet from the live HUD', (tester) async {
    final service = FakeRideRoomService(
      initialRiders: const [
        Rider(userId: 'user-1', displayName: 'Arjun', role: 'host'),
      ],
    );
    final tracker = FakeLocationTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    await _pumpPage(
      tester,
      service: service,
      tracker: tracker,
      qrBuilder: (context, {required code, roomName}) =>
          Text('FAKE QR $code · $roomName'),
    );

    expect(find.byTooltip('Show join QR'), findsNothing);

    await tester.enterText(_field('Room name'), 'Sunday coastal run');
    await tester.pump();
    await tester.tap(find.widgetWithText(NavButton, 'CREATE ROOM'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Show join QR'), findsOneWidget);
    await tester.tap(find.byTooltip('Show join QR'));
    await tester.pumpAndSettle();
    expect(find.text('FAKE QR ABC234 · Sunday coastal run'), findsOneWidget);
  });
}
