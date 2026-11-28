import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/core/verified_contacts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts empty', () {
    expect(VerifiedContacts(MemoryKeyValueStore()).isVerified('ayesha'), isFalse);
  });

  test('verifying is remembered after a restart', () async {
    final store = MemoryKeyValueStore();
    final first = VerifiedContacts(store);
    await first.setVerified('Ayesha', true);
    expect(first.isVerified('ayesha'), isTrue);

    final second = VerifiedContacts(store);
    await second.load();
    expect(second.isVerified('ayesha'), isTrue);
    expect(second.isVerified('bilal'), isFalse);
  });

  test('un-verifying removes the handle', () async {
    final store = MemoryKeyValueStore();
    final contacts = VerifiedContacts(store);
    await contacts.setVerified('bilal', true);
    await contacts.setVerified('bilal', false);

    final again = VerifiedContacts(store);
    await again.load();
    expect(again.isVerified('bilal'), isFalse);
  });

  test('broken saved data is ignored', () async {
    final store = MemoryKeyValueStore();
    await store.write(VerifiedContacts.storageKey, 'not json {{');
    final contacts = VerifiedContacts(store);
    await contacts.load();
    expect(contacts.isVerified('anyone'), isFalse);
  });

  test('listeners are told only when something changes', () async {
    final contacts = VerifiedContacts(MemoryKeyValueStore());
    var calls = 0;
    contacts.addListener(() => calls++);
    await contacts.setVerified('sara.k', true);
    await contacts.setVerified('sara.k', true);
    expect(calls, 1);
  });
}
