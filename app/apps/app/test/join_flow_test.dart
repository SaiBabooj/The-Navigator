import 'dart:async';

import 'package:core_services/core_services.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_navigator/feature_navigator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:navigator_app/src/join/join_page.dart';
import 'package:navigator_app/src/router.dart';
import 'package:shared_preferences/shared_preferences.dart';

RideRoom _room({
  String id = 'room-1',
  String code = 'ABC234',
  String name = 'Coastal run',
  String hostId = 'host-1',
  String hostName = 'Arjun',
}) {
  return RideRoom(
    id: id,
    code: code,
    name: name,
    hostId: hostId,
    hostName: hostName,
    status: 'active',
    createdAt: DateTime(2027, 1, 1),
  );
}

class _FakeRideService implements RideRoomService {
  _FakeRideService({RideRoom? joinedRoom, RideRoom? hostedRoom})
      : joinedRoom = joinedRoom ?? _room(),
        hostedRoom = hostedRoom ??
            _room(id: 'room-other', code: 'OTHER1', name: 'Hill loop');

  final RideRoom joinedRoom;
  final RideRoom hostedRoom;
  final joinCalls = <String>[];
  final joinNames = <String>[];
  final leaveCalls = <String>[];

  final _ridersController = StreamController<List<Rider>>.broadcast();
  final _roomController = StreamController<RideRoom>.broadcast();

  Future<void> close() async {
    await _ridersController.close();
    await _roomController.close();
  }

  @override
  Future<String> ensureSignedIn() async => 'user-2';

  @override
  Future<RideRoom> createRoom({
    required String name,
    required String hostName,
  }) async {
    return hostedRoom;
  }

  @override
  Future<RideRoom> joinByCode({
    required String code,
    required String displayName,
  }) async {
    joinCalls.add(code);
    joinNames.add(displayName);
    return joinedRoom;
  }

  @override
  Stream<List<Rider>> watchRiders(String roomId) {
    late final StreamController<List<Rider>> controller;
    StreamSubscription<List<Rider>>? sub;
    controller = StreamController<List<Rider>>(
      onListen: () {
        controller.add(const []);
        sub = _ridersController.stream.listen(controller.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  @override
  Stream<RideRoom> watchRoom(String roomId) {
    final room = roomId == hostedRoom.id ? hostedRoom : joinedRoom;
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
  }) async {}

  @override
  Future<void> leaveRoom(String roomId) async {
    leaveCalls.add(roomId);
  }

  @override
  Future<void> endRoom(String roomId) async {}
}

class _FakeTracker implements LocationTracker {
  final _controller = StreamController<LocationFix>.broadcast();

  Future<void> close() => _controller.close();

  @override
  Future<LocationAccess> ensureAccess() async => LocationAccess.granted;

  @override
  Stream<LocationFix> positions() => _controller.stream;

  @override
  Future<void> openSettings() async {}
}

Future<ProviderContainer> _container({
  required _FakeRideService service,
  required _FakeTracker tracker,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await AppPreferences.load();
  return ProviderContainer(
    overrides: [
      appPreferencesProvider.overrideWithValue(prefs),
      rideRoomServiceProvider.overrideWithValue(service),
      locationTrackerProvider.overrideWithValue(tracker),
    ],
  );
}

GoRouter _router(String initialLocation) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) => rideInviteRedirect(state.uri),
    routes: [
      GoRoute(
        path: '/join/:code',
        builder: (context, state) =>
            JoinPage(code: state.pathParameters['code']!),
      ),
      GoRoute(
        path: '/navigator',
        builder: (context, state) =>
            const Scaffold(body: Text('NAVIGATOR HUD')),
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) => const Scaffold(body: Text('MAP PAGE')),
      ),
      GoRoute(
        path: '/qr-space',
        builder: (context, state) =>
            const Scaffold(body: Text('QR SPACE PAGE')),
      ),
    ],
  );
}

Future<void> _pumpJoinApp(
  WidgetTester tester, {
  required ProviderContainer container,
  required String initialLocation,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = _router(initialLocation);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: NavTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );

void main() {
  group('rideInviteRedirect', () {
    test('maps custom-scheme invite links to the join route', () {
      expect(
        rideInviteRedirect(Uri.parse('thenavigator://join/ABC234')),
        '/join/ABC234',
      );
      expect(
        rideInviteRedirect(Uri.parse('thenavigator:///join/ABC234')),
        '/join/ABC234',
      );
    });

    test('leaves in-app locations and other links alone', () {
      expect(rideInviteRedirect(Uri.parse('/map')), isNull);
      expect(rideInviteRedirect(Uri.parse('/join/ABC234')), isNull);
      expect(
        rideInviteRedirect(Uri.parse('https://thenavigator.app/join/ABC234')),
        isNull,
      );
      expect(rideInviteRedirect(Uri.parse('thenavigator://join')), isNull);
    });
  });

  testWidgets('valid invite joins the room and opens the live HUD', (
    tester,
  ) async {
    final service = _FakeRideService();
    final tracker = _FakeTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = await _container(service: service, tracker: tracker);
    addTearDown(container.dispose);

    await _pumpJoinApp(
      tester,
      container: container,
      initialLocation: '/join/abc234',
    );

    expect(find.text('JOIN ROOM'), findsOneWidget);
    expect(find.text('ABC234'), findsOneWidget);

    await tester.enterText(_field('Your rider name'), 'Meera');
    await tester.tap(find.widgetWithText(NavButton, 'JOIN RIDE'));
    await tester.pumpAndSettle();

    expect(service.joinCalls, ['ABC234']);
    expect(service.joinNames, ['Meera']);
    expect(find.text('NAVIGATOR HUD'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('rider_name_v1'), 'Meera');
  });

  testWidgets('malformed invite explains the problem and offers QR Space', (
    tester,
  ) async {
    final service = _FakeRideService();
    final tracker = _FakeTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = await _container(service: service, tracker: tracker);
    addTearDown(container.dispose);

    await _pumpJoinApp(
      tester,
      container: container,
      initialLocation: '/join/xyz',
    );

    expect(find.text('INVITE NOT RECOGNISED'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavButton, 'OPEN QR SPACE'));
    await tester.pumpAndSettle();
    expect(find.text('QR SPACE PAGE'), findsOneWidget);
  });

  testWidgets('invite for another room offers leave and join', (tester) async {
    final service = _FakeRideService();
    final tracker = _FakeTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = await _container(service: service, tracker: tracker);
    addTearDown(container.dispose);

    await container
        .read(rideSessionProvider.notifier)
        .createRoom(roomName: 'Hill loop', riderName: 'Arjun');

    await _pumpJoinApp(
      tester,
      container: container,
      initialLocation: '/join/ABC234',
    );

    expect(find.text('YOU ARE IN ANOTHER RIDE'), findsOneWidget);
    expect(find.text('LEAVE & JOIN'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavButton, 'LEAVE & JOIN'));
    await tester.pumpAndSettle();

    expect(service.leaveCalls, ['room-other']);
    expect(service.joinCalls, ['ABC234']);
    expect(find.text('NAVIGATOR HUD'), findsOneWidget);
  });

  testWidgets('thenavigator:// invite URI lands on the join screen', (
    tester,
  ) async {
    final service = _FakeRideService();
    final tracker = _FakeTracker();
    addTearDown(service.close);
    addTearDown(tracker.close);
    final container = await _container(service: service, tracker: tracker);
    addTearDown(container.dispose);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = _router('/map');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: NavTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('MAP PAGE'), findsOneWidget);

    await router.routeInformationProvider.didPushRouteInformation(
      RouteInformation(uri: Uri.parse('thenavigator://join/ABC234')),
    );
    await tester.pumpAndSettle();

    expect(find.text('JOIN ROOM'), findsOneWidget);
    expect(find.text('ABC234'), findsOneWidget);
  });
}
