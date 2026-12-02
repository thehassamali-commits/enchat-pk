import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/panic_wiper.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keys, pins and verified marks are erased and the person is signed out',
      () async {
    final secrets = MemoryKeyStore();
    final store = MemoryKeyValueStore();
    await secrets.write('identity_seed_u1', [1, 2, 3]);
    await secrets.write('lock_pin_hash', [9, 9]);
    await store.write('peer_pin_u1_c1', 'key');
    await store.write('verified_contacts', '["ayesha"]');
    await store.write('protection_switches', '[]');
    var signedOut = 0;
    var forgot = 0;

    await PanicWiper(
      secrets: secrets,
      store: store,
      signOut: () async => signedOut++,
      forgetKeys: () => forgot++,
    ).wipe();

    expect(await secrets.read('identity_seed_u1'), isNull);
    expect(await store.read('peer_pin_u1_c1'), isNull);
    expect(await store.read('verified_contacts'), isNull);
    expect(signedOut, 1);
    expect(forgot, 1);
    // The PIN and the settings stay.
    expect(await secrets.read('lock_pin_hash'), [9, 9]);
    expect(await store.read('protection_switches'), '[]');
  });

  test('one failing step does not stop the others', () async {
    final secrets = MemoryKeyStore();
    final store = MemoryKeyValueStore();
    await secrets.write('identity_seed_u1', [1]);
    var signedOut = 0;

    await PanicWiper(
      secrets: secrets,
      store: store,
      signOut: () async {
        signedOut++;
        throw StateError('offline');
      },
      clearVerified: () async => throw StateError('boom'),
    ).wipe();

    expect(await secrets.read('identity_seed_u1'), isNull);
    expect(signedOut, 1);
  });
}
