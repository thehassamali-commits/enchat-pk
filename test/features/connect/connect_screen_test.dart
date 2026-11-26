import 'package:enchat_pk/features/connect/connect_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(ProtectionSettings settings) {
  return ChangeNotifierProvider<ProtectionSettings>.value(
    value: settings,
    child: const MaterialApp(home: ConnectScreen()),
  );
}

/// A taller test screen, so every button is visible and can be tapped.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('starts on My code', (tester) async {
    await tester.pumpWidget(_app(ProtectionSettings()));

    expect(find.text('Meet to connect'), findsOneWidget);
    expect(find.byKey(const ValueKey('my-code')), findsOneWidget);
  });

  testWidgets('Scan tab: meet-only On hides the handle box', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings(); // Private preset: meet-only is On
    await tester.pumpWidget(_app(settings));

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Meet to connect only is On'), findsOneWidget);
    expect(find.text('Request to connect'), findsNothing);
  });

  testWidgets('Scan tab: meet-only Off lets you type a handle', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings()
      ..setSwitch(ProtectionSwitch.meetToConnectOnly, false);
    await tester.pumpWidget(_app(settings));

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    expect(find.text('Request to connect'), findsOneWidget);

    // An invalid handle is refused ...
    await tester.enterText(find.byType(TextFormField), 'a');
    await tester.tap(find.text('Request to connect'));
    await tester.pump();
    expect(find.textContaining('3 to 20 characters'), findsOneWidget);

    // ... a valid one is accepted.
    await tester.enterText(find.byType(TextFormField), 'ayesha');
    await tester.tap(find.text('Request to connect'));
    await tester.pump();
    expect(find.textContaining('Request noted for @ayesha'), findsOneWidget);
  });
}
