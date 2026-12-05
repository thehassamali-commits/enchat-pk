import 'package:enchat_pk/core/crypto/e2ee_service.dart';
import 'package:enchat_pk/core/models/conversation.dart';
import 'package:enchat_pk/core/verified_contacts.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/features/safety/safety_code.dart';
import 'package:enchat_pk/features/safety/safety_code_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

// The 64-byte digest of the two test keys, made by Python (same one that
// Hassam's crypto tests use).
const _digestHex =
    'aff8d04e548618a12ca442b12ed80abf7648c0b43378b50ceadd170980f48dad'
    'e323d942b875487c4bae568259e2932a734452b829482ded7d82c35dce3f7aa7';

List<int> _bytes(String hex) => [
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ];

class _FakeKeys implements SafetyKeys {
  _FakeKeys({this.changed = false});

  bool changed;
  final List<String> trusted = [];

  @override
  Future<SafetyInfo> safetyInfo(String conversationId) async =>
      SafetyInfo(digest: _bytes(_digestHex), changed: changed);

  @override
  Future<void> trustCurrentPeerKey(String conversationId) async {
    trusted.add(conversationId);
    changed = false;
  }
}

final _chat = Conversation(
  id: 'chat-1',
  handle: 'ayesha',
  lastMessage: '',
  lastActivity: DateTime(2026, 12, 1),
);

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  test('the real code matches the Python answer', () {
    final code = SafetyCode.fromDigest(_bytes(_digestHex));
    expect(
      code.groups.join(' '),
      '19054 74273 62481 10463 79412 48684 57897 10701 77410 94012 16610 21034',
    );
    expect(code.digits.length, 60);
  });

  test('a short digest is refused', () {
    expect(() => SafetyCode.fromDigest([1, 2, 3]), throwsArgumentError);
  });

  test('small numbers keep their leading zeros', () {
    final code = SafetyCode.fromDigest(List<int>.filled(64, 0));
    expect(code.groups.first, '00000');
  });

  testWidgets('shows the real code and trusts the key on "Codes match"',
      (tester) async {
    _tall(tester);
    final keys = _FakeKeys();
    final contacts = VerifiedContacts(MemoryKeyValueStore());
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/safety', extra: _chat),
              child: const Text('go'),
            ),
          ),
        ),
        GoRoute(
          path: '/safety',
          builder: (_, _) => const SafetyCodeScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SafetyKeys?>.value(value: keys),
          ChangeNotifierProvider<VerifiedContacts>.value(value: contacts),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(find.text('19054'), findsOneWidget);
    expect(find.textContaining('real code'), findsOneWidget);

    await tester.tap(find.text('Codes match, mark as verified'));
    await tester.pumpAndSettle();
    expect(keys.trusted, ['chat-1']);
    expect(contacts.isVerified('ayesha'), isTrue);
  });

  testWidgets('a changed key shows the NEW-code warning', (tester) async {
    _tall(tester);
    final keys = _FakeKeys(changed: true);
    final contacts = VerifiedContacts(MemoryKeyValueStore());
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/safety', extra: _chat),
              child: const Text('go'),
            ),
          ),
        ),
        GoRoute(
          path: '/safety',
          builder: (_, _) => const SafetyCodeScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SafetyKeys?>.value(value: keys),
          ChangeNotifierProvider<VerifiedContacts>.value(value: contacts),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This code is NEW'), findsOneWidget);
  });
}
