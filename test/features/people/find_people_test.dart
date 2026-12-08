import 'package:enchat_pk/core/social/mock_social_repository.dart';
import 'package:enchat_pk/core/social/social_repository.dart';
import 'package:enchat_pk/features/people/find_people_screen.dart';
import 'package:enchat_pk/features/people/requests_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(Widget screen, {SocialRepository? repo, bool meetOnly = false}) {
  final settings = ProtectionSettings(startOff: true);
  if (meetOnly) settings.setSwitch(ProtectionSwitch.meetToConnectOnly, true);
  return MultiProvider(
    providers: [
      Provider<SocialRepository>.value(
        value: repo ?? MockSocialRepository(delay: Duration.zero),
      ),
      ChangeNotifierProvider<ProtectionSettings>.value(value: settings),
    ],
    child: MaterialApp(home: screen),
  );
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('find-field')), text);
  await tester.tap(find.byKey(const ValueKey('find-button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('find by handle, send a request, button becomes Requested',
      (tester) async {
    await tester.pumpWidget(_app(const FindPeopleScreen()));
    await _search(tester, 'zainab');

    expect(find.byKey(const ValueKey('found-zainab')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-zainab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('requested-zainab')), findsOneWidget);
    expect(find.byKey(const ValueKey('add-zainab')), findsNothing);
  });

  testWidgets('find by exact email', (tester) async {
    await tester.pumpWidget(_app(const FindPeopleScreen()));
    await _search(tester, 'usman@example.com');
    expect(find.byKey(const ValueKey('found-usman.k')), findsOneWidget);
  });

  testWidgets('nobody found shows a friendly note', (tester) async {
    await tester.pumpWidget(_app(const FindPeopleScreen()));
    await _search(tester, 'nobodyhere');
    expect(find.byKey(const ValueKey('find-empty')), findsOneWidget);
  });

  testWidgets('someone who asked me shows Accept and connects at once',
      (tester) async {
    await tester.pumpWidget(_app(const FindPeopleScreen()));
    await _search(tester, 'hira');
    await tester.tap(find.byKey(const ValueKey('accept-hira')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-hira')), findsOneWidget);
  });

  testWidgets('with "Meet to connect only" On, search is closed',
      (tester) async {
    await tester.pumpWidget(_app(const FindPeopleScreen(), meetOnly: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('meet-only-note')), findsOneWidget);
    expect(find.byKey(const ValueKey('find-field')), findsNothing);
  });

  testWidgets('requests: accept removes it from the list', (tester) async {
    await tester.pumpWidget(_app(const RequestsScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('request-hira')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('req-accept-hira')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('request-hira')), findsNothing);
    expect(find.text('No requests'), findsOneWidget);
  });

  testWidgets('requests: decline works, and a sent request can be cancelled',
      (tester) async {
    final repo = MockSocialRepository(delay: Duration.zero);
    // The demo repository waits with a real timer, so run it outside the
    // fake clock of the test.
    await tester.runAsync(() async {
      final zainab = (await repo.search('zainab')).single;
      await repo.sendRequest(zainab);
    });

    await tester.pumpWidget(_app(const RequestsScreen(), repo: repo));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('req-cancel-zainab')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('req-decline-hira')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('request-hira')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('req-cancel-zainab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('request-zainab')), findsNothing);
  });
}
