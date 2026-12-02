import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/crypto/e2ee_service.dart';
import 'package:enchat_pk/core/crypto/identity_service.dart';
import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/crypto/message_crypto.dart';
import 'package:enchat_pk/core/crypto/public_key_directory.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// A pretend server: remembers each person's public key and who is in the
/// chat, like the real database functions do.
class _FakeServer {
  final Map<String, String> keys = {};
  final Map<String, List<String>> chats = {'chat-1': ['alice', 'bob']};
}

class _FakeDirectory implements PublicKeyDirectory {
  _FakeDirectory(this.server, this.me);

  final _FakeServer server;
  final String me;

  @override
  Future<void> publish(String publicKeyBase64) async {
    server.keys[me] = publicKeyBase64;
  }

  @override
  Future<String?> peerKey(String conversationId) async {
    final members = server.chats[conversationId];
    if (members == null || !members.contains(me)) {
      throw const ChatFailure('not available');
    }
    final other = members.firstWhere((m) => m != me);
    return server.keys[other];
  }
}

E2eeService _phone(
  _FakeServer server,
  String me, {
  KeyStore? keys,
  KeyValueStore? pins,
}) {
  final crypto = MessageCrypto();
  return E2eeService(
    identity: IdentityService(
      store: keys ?? MemoryKeyStore(),
      crypto: crypto,
      currentUserId: () => me,
    ),
    directory: _FakeDirectory(server, me),
    pins: pins ?? MemoryKeyValueStore(),
    currentUserId: () => me,
    crypto: crypto,
    peerKeyRefresh: Duration.zero, // always ask the server in tests
  );
}

void main() {
  test('Alice writes, Bob reads, and the server sees only scrambled text',
      () async {
    final server = _FakeServer();
    final alice = _phone(server, 'alice');
    final bob = _phone(server, 'bob');
    await alice.ensureKeyPublished();
    await bob.ensureKeyPublished();

    final stored = await alice.encrypt('chat-1', 'meet at 5');
    expect(stored.startsWith('v1.'), isTrue);
    expect(stored.contains('meet'), isFalse);

    expect(await bob.decrypt('chat-1', 'alice', stored), 'meet at 5');
    // Alice can read her own message too.
    expect(await alice.decrypt('chat-1', 'alice', stored), 'meet at 5');
  });

  test('a friend who has no key yet gives a clear message', () async {
    final server = _FakeServer();
    final alice = _phone(server, 'alice');
    await alice.ensureKeyPublished();
    expect(
      alice.encrypt('chat-1', 'hello'),
      throwsA(
        isA<ChatFailure>().having(
          (e) => e.message,
          'message',
          contains('not turned on encryption'),
        ),
      ),
    );
  });

  test('the same keys are used again after a restart', () async {
    final server = _FakeServer();
    final keys = MemoryKeyStore();
    final first = _phone(server, 'alice', keys: keys);
    await first.ensureKeyPublished();
    final published = server.keys['alice'];

    final second = _phone(server, 'alice', keys: keys);
    await second.ensureKeyPublished();
    expect(server.keys['alice'], published);
  });

  test('two people on one phone get different keys', () async {
    final server = _FakeServer();
    final keys = MemoryKeyStore();
    await _phone(server, 'alice', keys: keys).ensureKeyPublished();
    await _phone(server, 'bob', keys: keys).ensureKeyPublished();
    expect(server.keys['alice'], isNot(server.keys['bob']));
  });

  test('both phones show the same safety digest', () async {
    final server = _FakeServer();
    final alice = _phone(server, 'alice');
    final bob = _phone(server, 'bob');
    await alice.ensureKeyPublished();
    await bob.ensureKeyPublished();
    final a = await alice.safetyInfo('chat-1');
    final b = await bob.safetyInfo('chat-1');
    expect(a.digest, b.digest);
    expect(a.digest.length, 64);
    expect(a.changed, isFalse);
  });

  test('safetyInfo still works after a key change and says "changed"',
      () async {
    final server = _FakeServer();
    final alice = _phone(server, 'alice');
    await alice.ensureKeyPublished();
    await _phone(server, 'bob').ensureKeyPublished();
    await alice.encrypt('chat-1', 'first'); // pins Bob's first key
    final before = await alice.safetyInfo('chat-1');

    await _phone(server, 'bob').ensureKeyPublished(); // Bob's key changes
    final after = await alice.safetyInfo('chat-1');
    expect(after.changed, isTrue);
    expect(after.digest, isNot(before.digest));

    await alice.trustCurrentPeerKey('chat-1');
    expect((await alice.safetyInfo('chat-1')).changed, isFalse);
  });

  test('a changed friend key is refused until the person trusts it', () async {
    final server = _FakeServer();
    final alice = _phone(server, 'alice');
    await alice.ensureKeyPublished();
    await _phone(server, 'bob').ensureKeyPublished();

    // First use: Alice remembers Bob's key.
    await alice.encrypt('chat-1', 'first');

    // Bob gets a new phone (or someone is in the middle): a new key appears.
    await _phone(server, 'bob').ensureKeyPublished();

    await expectLater(
      alice.encrypt('chat-1', 'second'),
      throwsA(isA<KeyChangedFailure>()),
    );
    await expectLater(
      alice.decrypt('chat-1', 'bob', 'v1.whatever'),
      throwsA(isA<KeyChangedFailure>()),
    );

    // Alice compares the safety code in person and accepts.
    await alice.trustCurrentPeerKey('chat-1');
    expect(await alice.encrypt('chat-1', 'second'), startsWith('v1.'));
  });

  test('a stranger cannot ask for the keys of a chat', () async {
    final server = _FakeServer();
    final carol = _phone(server, 'carol');
    await carol.ensureKeyPublished();
    expect(carol.encrypt('chat-1', 'hi'), throwsA(isA<ChatFailure>()));
  });

  test('without a signed-in person nothing works', () async {
    final server = _FakeServer();
    final crypto = MessageCrypto();
    final service = E2eeService(
      identity: IdentityService(
        store: MemoryKeyStore(),
        crypto: crypto,
        currentUserId: () => null,
      ),
      directory: _FakeDirectory(server, 'x'),
      pins: MemoryKeyValueStore(),
      currentUserId: () => null,
    );
    expect(service.ensureKeyPublished(), throwsA(isA<ChatFailure>()));
  });
}
