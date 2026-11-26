import 'package:enchat_pk/features/safety/safety_code.dart';
import 'package:enchat_pk/features/safety/safety_code_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A taller test screen, so every button is visible and can be tapped.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('shows the code of the two friends', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      const MaterialApp(home: SafetyCodeScreen(handle: 'ayesha')),
    );

    final first = SafetyCode.between('you', 'ayesha').groups.first;
    expect(find.text(first), findsWidgets);
    expect(find.textContaining('@ayesha'), findsWidgets);
  });

  testWidgets('"match" shows Verified, "do not match" shows a warning', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      const MaterialApp(home: SafetyCodeScreen(handle: 'ayesha')),
    );

    await tester.tap(find.text('Codes match, mark as verified'));
    await tester.pump();
    expect(find.textContaining('Verified'), findsOneWidget);

    await tester.tap(find.text('Codes do not match'));
    await tester.pump();
    expect(find.textContaining('Do not send private messages'), findsOneWidget);
    expect(find.textContaining('Verified'), findsNothing);
  });
}
