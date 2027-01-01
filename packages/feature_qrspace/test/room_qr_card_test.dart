import 'package:core_ui/core_ui.dart';
import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

Future<void> _pumpCard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: NavTheme.light(),
      home: const Scaffold(
        body: RoomQrCard(code: 'abc234', roomName: 'Sunday coastal run'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the QR for the room invite link', (tester) async {
    await _pumpCard(tester);

    expect(find.text('SCAN TO JOIN'), findsOneWidget);
    expect(find.text('SUNDAY COASTAL RUN'), findsOneWidget);
    expect(find.text('ABC234'), findsOneWidget);
    expect(find.text('thenavigator://join/ABC234'), findsOneWidget);

    final qr = tester.widget<QrImageView>(find.byType(QrImageView));
    expect(qr.semanticsLabel, contains('ABC234'));
  });

  testWidgets('copy buttons put the code and invite link on the clipboard', (
    tester,
  ) async {
    final clipboard = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<Object?, Object?>;
        clipboard.add(args['text']! as String);
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await _pumpCard(tester);

    await tester.tap(find.widgetWithText(NavButton, 'COPY CODE'));
    await tester.pumpAndSettle();
    expect(clipboard, ['ABC234']);
    expect(find.text('Room code ABC234 copied'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavButton, 'COPY INVITE LINK'));
    await tester.pumpAndSettle();
    expect(clipboard.last, 'thenavigator://join/ABC234');
    expect(find.text('Invite link copied'), findsOneWidget);
  });
}
