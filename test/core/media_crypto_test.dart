import 'dart:convert';
import 'dart:typed_data';

import 'package:enchat_pk/core/crypto/message_crypto.dart' show DecryptFailure;
import 'package:enchat_pk/core/media/media_crypto.dart';
import 'package:enchat_pk/core/media/media_ref.dart';
import 'package:enchat_pk/core/models/message_payload.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final crypto = MediaCrypto();
  final data = Uint8List.fromList(List<int>.generate(2000, (i) => i % 251));
  const path = 'chat1/user1/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.bin';

  test('a file is scrambled, and the right key brings it back', () async {
    final sealed = await crypto.encrypt(data, path);
    expect(sealed.blob.length, data.length + 12 + 16);
    // The bytes after the 12 byte nonce are not the original bytes.
    expect(sealed.blob.sublist(12, 20), isNot(data.sublist(0, 8)));
    final back = await crypto.decrypt(sealed.blob, sealed.key, path);
    expect(back, data);
  });

  test('every file gets its own key and nonce', () async {
    final a = await crypto.encrypt(data, path);
    final b = await crypto.encrypt(data, path);
    expect(a.key, isNot(b.key));
    expect(a.blob, isNot(b.blob));
    expect(base64.decode(a.key).length, 32);
  });

  test('a wrong key, another path or a changed byte is refused', () async {
    final sealed = await crypto.encrypt(data, path);
    final other = await crypto.encrypt(data, path);

    expect(
      () => crypto.decrypt(sealed.blob, other.key, path),
      throwsA(isA<DecryptFailure>()),
    );
    // The server cannot hand out this file under another path.
    expect(
      () => crypto.decrypt(sealed.blob, sealed.key, 'chat1/user1/other.bin'),
      throwsA(isA<DecryptFailure>()),
    );
    final changed = Uint8List.fromList(sealed.blob)..[40] ^= 1;
    expect(
      () => crypto.decrypt(changed, sealed.key, path),
      throwsA(isA<DecryptFailure>()),
    );
    expect(
      () => crypto.decrypt(Uint8List(5), sealed.key, path),
      throwsA(isA<DecryptFailure>()),
    );
  });

  group('MediaRef inside a message', () {
    const ref = MediaRef(
      kind: MediaKind.image,
      path: path,
      key: 'a2V5',
      size: 1234,
      width: 800,
      height: 600,
    );

    test('a picture with a caption and a quote survives encode and decode', () {
      const quote = ReplyRef(id: 'm1', snippet: 'hi', byAuthor: false);
      final text = MessagePayload.encode('look', quote, media: ref);
      final back = MessagePayload.decode(text);
      expect(back.text, 'look');
      expect(back.reply?.id, 'm1');
      expect(back.media?.kind, MediaKind.image);
      expect(back.media?.path, path);
      expect(back.media?.key, 'a2V5');
      expect(back.media?.width, 800);
      expect(back.media?.height, 600);
    });

    test('a voice note keeps its length and has no caption', () {
      const voice = MediaRef(
        kind: MediaKind.voice,
        path: path,
        key: 'a2V5',
        size: 900,
        durationMs: 7300,
      );
      final back = MessagePayload.decode(
        MessagePayload.encode('', null, media: voice),
      );
      expect(back.text, '');
      expect(back.media?.kind, MediaKind.voice);
      expect(back.media?.durationMs, 7300);
    });

    test('plain text and old replies are unchanged', () {
      expect(MessagePayload.encode('hello', null), 'hello');
      expect(MessagePayload.decode('hello').media, isNull);
      final reply = MessagePayload.encode(
        'ok',
        const ReplyRef(id: 'x', snippet: 'y', byAuthor: true),
      );
      expect(MessagePayload.decode(reply).media, isNull);
    });

    test('a damaged attachment is ignored, never a crash', () {
      for (final bad in [
        '\u0001{"t":"x","m":5}',
        '\u0001{"t":"x","m":{"k":"z","p":"a","x":"b","z":1}}',
        '\u0001{"t":"x","m":{"k":"i","p":"","x":"b","z":1}}',
        '\u0001{"t":"x","m":{"k":"i","p":"a","x":"b"}}',
      ]) {
        final back = MessagePayload.decode(bad);
        expect(back.text, 'x');
        expect(back.media, isNull);
      }
    });
  });
}
