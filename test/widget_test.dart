import 'package:enchat_pk/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts on the splash and lock screen', (tester) async {
    await tester.pumpWidget(const EnchatApp());
    await tester.pumpAndSettle();
    expect(find.text('Splash & lock'), findsWidgets);
  });
}
