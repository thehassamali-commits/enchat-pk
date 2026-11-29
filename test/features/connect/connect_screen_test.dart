import 'package:enchat_pk/core/connect/connect_repository.dart';
import 'package:enchat_pk/core/connect/mock_connect_repository.dart';
import 'package:enchat_pk/features/connect/connect_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// A fake camera: a box with a button that "scans" the given text.
Widget _fakeScanner(BuildContext context, ValueChanged<String> onCode) {
  return Center(
    child: TextButton(
      onPressed: () => onCode('enchat:connect:AAAAAAAAAA'),
      child: const Text('fake scan'),
    ),
  );
}

class _FailingRepo extends MockConnectRepository {
  _FailingRepo() : super(delay: Duration.zero);

  @override
  Future<String> redeem(String code) =>
      throw const ConnectFailure('That code is wrong, already used or expired.');
}

Widget _app(
  ProtectionSettings settings, {
  ConnectRepository? repo,
  void Function(BuildContext)? onConnected,
}) {
  return MultiProvider(
    providers: [
      Provider<ConnectRepository>.value(
        value: repo ?? MockConnectRepository(delay: Duration.zero),
      ),
      ChangeNotifierProvider<ProtectionSettings>.value(value: settings),
    ],
    child: MaterialApp(
      home: ConnectScreen(
        scannerBuilder: _fakeScanner,
        onConnected: onConnected ?? (_) {},
      ),
    ),
  );
}

/// A taller test screen, so every button is visible and can be tapped.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('My code shows a real QR picture and the code in words',
      (tester) async {
    _tall(tester);
    await tester.pumpWidget(_app(ProtectionSettings()));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.byKey(const ValueKey('code-text')), findsOneWidget);
    expect(find.textContaining('Works once'), findsOneWidget);
  });

  testWidgets('Make a new code replaces the code', (tester) async {
    _tall(tester);
    await tester.pumpWidget(_app(ProtectionSettings()));
    await tester.pumpAndSettle();
    final before =
        tester.widget<Text>(find.byKey(const ValueKey('code-text'))).data;

    await tester.tap(find.text('Make a new code'));
    await tester.pumpAndSettle();
    final after =
        tester.widget<Text>(find.byKey(const ValueKey('code-text'))).data;

    expect(after, isNot(before));
  });

  testWidgets('scanning a good code connects and calls onConnected',
      (tester) async {
    _tall(tester);
    var connected = false;
    await tester.pumpWidget(
      _app(ProtectionSettings(), onConnected: (_) => connected = true),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fake scan'));
    await tester.pumpAndSettle();

    expect(connected, isTrue);
  });

  testWidgets('a refused code shows the reason and does not connect',
      (tester) async {
    _tall(tester);
    var connected = false;
    await tester.pumpWidget(
      _app(
        ProtectionSettings(),
        repo: _FailingRepo(),
        onConnected: (_) => connected = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fake scan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('already used or expired'), findsOneWidget);
    expect(connected, isFalse);
  });

  testWidgets('Scan tab: meet-only On hides the typing box', (tester) async {
    _tall(tester);
    await tester.pumpWidget(_app(ProtectionSettings())); // Private preset
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Meet to connect only is On'), findsOneWidget);
    expect(find.text('Connect'), findsNothing);
  });

  testWidgets('Scan tab: meet-only Off lets you type a code', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings()
      ..setSwitch(ProtectionSwitch.meetToConnectOnly, false);
    var connected = false;
    await tester.pumpWidget(
      _app(settings, onConnected: (_) => connected = true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    // A wrong shape is refused before it goes anywhere.
    await tester.enterText(find.byType(TextFormField), 'abc');
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(find.textContaining('10 letters and digits'), findsOneWidget);
    expect(connected, isFalse);

    // A good code connects.
    await tester.enterText(find.byType(TextFormField), '3f9a0 c27b1');
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(connected, isTrue);
  });
}
