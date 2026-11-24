import 'package:enchat_pk/features/auth/pin_pad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('tapping keys reports digits and backspace', (tester) async {
    final digits = <String>[];
    var backspaces = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PinPad(
            onDigit: digits.add,
            onBackspace: () => backspaces++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('pin-key-1')));
    await tester.tap(find.byKey(const ValueKey('pin-key-0')));
    await tester.tap(find.byKey(const ValueKey('pin-key-backspace')));

    expect(digits, ['1', '0']);
    expect(backspaces, 1);
  });
}
