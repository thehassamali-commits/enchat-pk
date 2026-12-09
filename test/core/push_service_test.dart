import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/panic_wiper.dart';
import 'package:enchat_pk/core/notifications/push_service.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a tapped notification goes to the right screen', () {
    expect(pushRouteFor({'type': 'request'}), '/requests');
    expect(pushRouteFor({'type': 'message', 'conn': 'x'}), '/chats');
    expect(pushRouteFor({'type': 'accepted'}), '/chats');
    expect(pushRouteFor(<String, dynamic>{}), '/chats');
  });

  test('the wipe also stops notifications, before signing out', () async {
    final order = <String>[];
    await PanicWiper(
      secrets: MemoryKeyStore(),
      store: MemoryKeyValueStore(),
      signOut: () async => order.add('signOut'),
      forgetPush: () async => order.add('forgetPush'),
    ).wipe();
    expect(order, ['forgetPush', 'signOut']);
  });

  test('a failing push step does not stop the wipe', () async {
    var signedOut = false;
    await PanicWiper(
      secrets: MemoryKeyStore(),
      store: MemoryKeyValueStore(),
      signOut: () async => signedOut = true,
      forgetPush: () async => throw Exception('no network'),
    ).wipe();
    expect(signedOut, isTrue);
  });
}
