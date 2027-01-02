import 'package:core_ui/core_ui.dart';
import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder _field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );

Future<void> _pumpPage(
  WidgetTester tester, {
  ValueChanged<String>? onJoinCode,
  QrScannerBuilder? scannerBuilder,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: NavTheme.light(),
      home: Scaffold(
        body: QrSpacePage(
          onJoinCode: onJoinCode,
          scannerBuilder: scannerBuilder,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('page shows scan and code-entry sections', (tester) async {
    await _pumpPage(tester);

    expect(find.text('JOIN A RIDE IN ONE SCAN'), findsOneWidget);
    expect(find.text('SCAN A RIDE QR'), findsOneWidget);
    expect(find.text('ENTER A ROOM CODE'), findsOneWidget);
    expect(find.widgetWithText(NavButton, 'OPEN SCANNER'), findsOneWidget);
    expect(find.widgetWithText(NavButton, 'JOIN RIDE'), findsOneWidget);
  });

  testWidgets('manual code entry validates and forwards a normalised code', (
    tester,
  ) async {
    final joins = <String>[];
    await _pumpPage(tester, onJoinCode: joins.add);

    await tester.tap(find.widgetWithText(NavButton, 'JOIN RIDE'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the 6-character room code'), findsOneWidget);
    expect(joins, isEmpty);

    await tester.enterText(_field('Room code'), 'ride42');
    await tester.tap(find.widgetWithText(NavButton, 'JOIN RIDE'));
    await tester.pumpAndSettle();
    expect(joins, ['RIDE42']);
  });

  testWidgets('scanned code is forwarded through the scanner builder', (
    tester,
  ) async {
    final joins = <String>[];
    Widget fakeScanner(
      BuildContext context, {
      required ValueChanged<String> onDetected,
    }) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => onDetected('xyz789'),
            child: const Text('SIMULATE SCAN'),
          ),
        ),
      );
    }

    await _pumpPage(
      tester,
      onJoinCode: joins.add,
      scannerBuilder: fakeScanner,
    );

    await tester.tap(find.widgetWithText(NavButton, 'OPEN SCANNER'));
    await tester.pumpAndSettle();
    expect(find.text('SIMULATE SCAN'), findsOneWidget);

    await tester.tap(find.text('SIMULATE SCAN'));
    await tester.pumpAndSettle();
    expect(find.text('SCAN A RIDE QR'), findsOneWidget);
    expect(joins, ['XYZ789']);
  });
}
