import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:enchat_pk/core/crypto/message_crypto.dart';
import 'package:enchat_pk/core/crypto/pair_digest.dart';
import 'package:flutter_test/flutter_test.dart';

// "Known answers" made with Python's `cryptography` library (an independent
// implementation). If our Dart code gives the same bytes, it follows the
// standards (X25519, HKDF-SHA256, AES-256-GCM, SHA-256).
final List<int> _seedA = List<int>.generate(32, (i) => 1 + i);
final List<int> _seedB = List<int>.generate(32, (i) => 101 + i);
const String _pubA = 'B6N8vBQgk8i3VdwbEOhstCY3StFqqFPtC9/AsrhtHHw=';
const String _pubB = 'VxR2nRFr92Q2rnS8eT0sMK0ZA8WaxSc4BcfiaYtBDDY=';
const String _conv = '11111111-2222-3333-4444-555555555555';
const String _sender = '99999999-8888-7777-6666-555555555555';
const String _keyHex =
    'd4f824767f0d53427f9bf9d890c22237be595cd5a96d681f0d77b8c80b838777';
const String _body =
    'v1.oKGio6SlpqeoqaqrD6kMUbPsjzr9Ev4l4Xn2V_GyXY5wv39HHrr0xzqdJm7xn_wQKA';
const String _digestHex =
    'aff8d04e548618a12ca442b12ed80abf7648c0b43378b50ceadd170980f48dad'
    'e323d942b875487c4bae568259e2932a734452b829482ded7d82c35dce3f7aa7';

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  final crypto = MessageCrypto();

  test('public keys match the Python answers', () async {
    final a = await crypto.keyPairFromSeed(_seedA);
    final b = await crypto.keyPairFromSeed(_seedB);
    expect(base64.encode(await crypto.publicKeyOf(a)), _pubA);
    expect(base64.encode(await crypto.publicKeyOf(b)), _pubB);
  });

  test('both phones derive the same message key (and it matches Python)',
      () async {
    final a = await crypto.keyPairFromSeed(_seedA);
    final b = await crypto.keyPairFromSeed(_seedB);
    final keyA = await crypto.conversationKey(
      mine: a,
      theirPublicKey: base64.decode(_pubB),
      conversationId: _conv,
    );
    final keyB = await crypto.conversationKey(
      mine: b,
      theirPublicKey: base64.decode(_pubA),
      conversationId: _conv,
    );
    expect(_hex(await keyA.extractBytes()), _keyHex);
    expect(_hex(await keyB.extractBytes()), _keyHex);
  });

  test('another chat gets another key', () async {
    final a = await crypto.keyPairFromSeed(_seedA);
    final one = await crypto.conversationKey(
      mine: a,
      theirPublicKey: base64.decode(_pubB),
      conversationId: _conv,
    );
    final two = await crypto.conversationKey(
      mine: a,
      theirPublicKey: base64.decode(_pubB),
      conversationId: 'another-chat',
    );
    expect(await one.extractBytes(), isNot(await two.extractBytes()));
  });

  test('encrypting with a fixed nonce gives exactly the Python text', () async {
    final key = SecretKey(List<int>.generate(32, (i) {
      final hex = _keyHex.substring(i * 2, i * 2 + 2);
      return int.parse(hex, radix: 16);
    }));
    final body = await crypto.encrypt(
      text: 'Salam, this is a test',
      key: key,
      aad: crypto.aad(_conv, _sender),
      nonce: List<int>.generate(12, (i) => 0xa0 + i),
    );
    expect(body, _body);
  });

  test('a message from Python decrypts in Dart', () async {
    final key = SecretKey(List<int>.generate(32, (i) {
      return int.parse(_keyHex.substring(i * 2, i * 2 + 2), radix: 16);
    }));
    final text = await crypto.decrypt(
      body: _body,
      key: key,
      aad: crypto.aad(_conv, _sender),
    );
    expect(text, 'Salam, this is a test');
  });

  test('round trip with emoji and Urdu text', () async {
    final key = await crypto.conversationKey(
      mine: await crypto.keyPairFromSeed(_seedA),
      theirPublicKey: base64.decode(_pubB),
      conversationId: _conv,
    );
    const text = 'سلام 👋 hello';
    final body = await crypto.encrypt(
      text: text,
      key: key,
      aad: crypto.aad(_conv, _sender),
    );
    expect(body.startsWith('v1.'), isTrue);
    expect(body.contains(text), isFalse);
    expect(
      await crypto.decrypt(body: body, key: key, aad: crypto.aad(_conv, _sender)),
      text,
    );
  });

  test('two encryptions of the same text differ (random nonce)', () async {
    final key = SecretKey(List<int>.filled(32, 7));
    final a = await crypto.encrypt(text: 'same', key: key, aad: const []);
    final b = await crypto.encrypt(text: 'same', key: key, aad: const []);
    expect(a, isNot(b));
  });

  test('a changed message is refused', () async {
    final key = SecretKey(List<int>.filled(32, 9));
    final body = await crypto.encrypt(text: 'hello', key: key, aad: const []);
    // Change one letter in the middle of the scrambled text.
    final at = body.length ~/ 2;
    final letter = body.codeUnitAt(at) == 65 ? 'B' : 'A';
    final changed = body.substring(0, at) + letter + body.substring(at + 1);
    expect(
      crypto.decrypt(body: changed, key: key, aad: const []),
      throwsA(isA<DecryptFailure>()),
    );
  });

  test('the wrong key, or other "extra data", is refused', () async {
    final key = SecretKey(List<int>.filled(32, 1));
    final other = SecretKey(List<int>.filled(32, 2));
    final body = await crypto.encrypt(
      text: 'hello',
      key: key,
      aad: crypto.aad(_conv, _sender),
    );
    expect(
      crypto.decrypt(body: body, key: other, aad: crypto.aad(_conv, _sender)),
      throwsA(isA<DecryptFailure>()),
    );
    // The server moved the message to another chat: refused.
    expect(
      crypto.decrypt(body: body, key: key, aad: crypto.aad('other', _sender)),
      throwsA(isA<DecryptFailure>()),
    );
    // The server changed the sender: refused.
    expect(
      crypto.decrypt(body: body, key: key, aad: crypto.aad(_conv, 'someone')),
      throwsA(isA<DecryptFailure>()),
    );
  });

  test('text that is not in the v1 format is refused', () {
    final key = SecretKey(List<int>.filled(32, 1));
    expect(
      crypto.decrypt(body: 'hello', key: key, aad: const []),
      throwsA(isA<DecryptFailure>()),
    );
    expect(
      crypto.decrypt(body: 'v1.@@@', key: key, aad: const []),
      throwsA(isA<DecryptFailure>()),
    );
  });

  test('the safety digest is the same in both orders and matches Python',
      () async {
    final a = base64.decode(_pubA);
    final b = base64.decode(_pubB);
    final one = await pairDigest(a, b);
    final two = await pairDigest(b, a);
    expect(one, two);
    expect(_hex(one), _digestHex);
    expect(one.length, 64);
  });

  test('a different key gives a different digest', () async {
    final a = base64.decode(_pubA);
    final b = base64.decode(_pubB);
    final evil = List<int>.filled(32, 5);
    expect(await pairDigest(a, b), isNot(await pairDigest(a, evil)));
  });
}
