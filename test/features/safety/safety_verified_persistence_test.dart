import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/core/verified_contacts.dart';
import 'package:enchat_pk/features/safety/safety_code_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(VerifiedContacts contacts) {
  return ChangeNotifierProvider<VerifiedContacts>.value(
    value: contacts,
    child: const MaterialApp(home: SafetyCodeScreen(handle: 'ayesha')),
  );
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('"match" is remembered for this friend', (tester) async {
    _tall(tester);
    final contacts = VerifiedContacts(MemoryKeyValueStore());
    await tester.pumpWidget(_app(contacts));

    await tester.tap(find.text('Codes match, mark as verified'));
    await tester.pump();

    expect(contacts.isVerified('ayesha'), isTrue);
  });

  testWidgets('"do not match" removes the verified mark', (tester) async {
    _tall(tester);
    final contacts = VerifiedContacts(MemoryKeyValueStore());
    await contacts.setVerified('ayesha', true);
    await tester.pumpWidget(_app(contacts));

    await tester.tap(find.text('Codes do not match'));
    await tester.pump();

    expect(contacts.isVerified('ayesha'), isFalse);
  });

  testWidgets('opening the screen again shows Verified straight away',
      (tester) async {
    _tall(tester);
    final contacts = VerifiedContacts(MemoryKeyValueStore());
    await contacts.setVerified('ayesha', true);
    await tester.pumpWidget(_app(contacts));

    expect(find.textContaining('Verified. @ayesha'), findsOneWidget);
  });
}
