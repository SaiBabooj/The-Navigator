import 'package:core_services/core_services.dart';
import 'package:feature_map/feature_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:navigator_app/src/app.dart';
import 'package:navigator_app/src/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester, {required bool onboardingSeen}) async {
  SharedPreferences.setMockInitialValues({
    if (onboardingSeen) 'onboarding_seen_v1': true,
  });
  final preferences = await AppPreferences.load();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(preferences),
        // The native map platform view cannot be created in the test harness.
        mapCanvasBuilderProvider.overrideWithValue(
          (context, {required onMapCreated, required onStyleLoaded}) =>
              const ColoredBox(color: Color(0xFFF4E8C8)),
        ),
      ],
      child: const NavigatorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('walks through onboarding and lands on the Map module', (tester) async {
    await _pumpApp(tester, onboardingSeen: false);

    expect(find.text('CHARTS FOR THE OPEN ROAD'), findsOneWidget);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('FOUR TOOLS'), findsOneWidget);
    expect(find.text('MAP'), findsWidgets);
    expect(find.text('NAVIGATOR'), findsWidgets);
    expect(find.text('QR SPACE'), findsWidgets);
    expect(find.text('REQUEST'), findsWidgets);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('BEFORE YOU RIDE'), findsOneWidget);

    await tester.tap(find.text('START THE RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('Search places, towns, landmarks'), findsOneWidget);
  });

  testWidgets('skip finishes onboarding and marks it seen', (tester) async {
    await _pumpApp(tester, onboardingSeen: false);

    await tester.tap(find.text('SKIP'));
    await tester.pumpAndSettle();

    expect(find.text('Search places, towns, landmarks'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_seen_v1'), isTrue);
  });

  testWidgets('brand chip opens Start page and segments switch modules', (tester) async {
    await _pumpApp(tester, onboardingSeen: true);

    await tester.tap(find.text('THE NAVIGATOR'));
    await tester.pumpAndSettle();
    expect(find.text('START'), findsOneWidget);
    expect(find.text('MAP'), findsOneWidget);
    expect(find.text('NAVIGATOR'), findsOneWidget);
    expect(find.text('QR SPACE'), findsOneWidget);
    expect(find.text('REQUEST'), findsOneWidget);

    await tester.tap(find.text('QR SPACE'));
    await tester.pumpAndSettle();
    expect(find.text('JOIN A RIDE IN ONE SCAN'), findsOneWidget);

    await tester.tap(find.text('MAP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('THE NAVIGATOR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('REQUEST'));
    await tester.pumpAndSettle();
    expect(find.text('RIDERS NEAR YOU'), findsOneWidget);
  });

  testWidgets('opens on Map when onboarding was already seen and switches modules',
      (tester) async {
    await _pumpApp(tester, onboardingSeen: true);

    expect(find.text('Search places, towns, landmarks'), findsOneWidget);
    expect(find.text('PLAN'), findsOneWidget);
    expect(find.text('SAVED'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);

    await tester.tap(find.text('NAVIGATOR'));
    await tester.pumpAndSettle();
    expect(find.text('LEAD THE RIDE, TOGETHER'), findsOneWidget);

    await tester.tap(find.text('QR SPACE'));
    await tester.pumpAndSettle();
    expect(find.text('JOIN A RIDE IN ONE SCAN'), findsOneWidget);

    await tester.tap(find.text('REQUEST'));
    await tester.pumpAndSettle();
    expect(find.text('RIDERS NEAR YOU'), findsOneWidget);
  });
}
