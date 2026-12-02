import 'dart:convert';

import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/app_lock_service.dart';
import 'package:enchat_pk/core/lock/unlock_log.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';

/// A clock the test can move forward.
class _Clock {
  DateTime now = DateTime(2026, 12, 3, 10);
  DateTime call() => now;
}

AppLockService _service(
  MemoryKeyStore secrets, {
  _Clock? clock,
  UnlockLog? log,
  Future<void> Function()? onPanic,
}) {
  return AppLockService(
    secrets: secrets,
    log: log,
    onPanic: onPanic,
    clock: clock?.call,
    iterations: 1, // fast in tests
  );
}

void main() {
  test('a new phone has no PIN and unlock just works', () async {
    final lock = _service(MemoryKeyStore());
    await lock.load();
    expect(lock.isConfigured, isFalse);
    final result = await lock.unlock('0000');
    expect(result.outcome, UnlockOutcome.ok);
  });

  test('right PIN unlocks, wrong PIN does not', () async {
    final lock = _service(MemoryKeyStore());
    await lock.configure(pin: '1234');
    expect(lock.isConfigured, isTrue);

    final wrong = await lock.unlock('9999');
    expect(wrong.outcome, UnlockOutcome.wrong);
    expect(wrong.triesLeft, 2);

    final right = await lock.unlock('1234');
    expect(right.outcome, UnlockOutcome.ok);
  });

  test('the PIN itself is never stored', () async {
    final secrets = MemoryKeyStore();
    final lock = _service(secrets);
    await lock.configure(pin: '1234', panicPin: '4321');
    for (final name in [
      'lock_salt',
      'lock_pin_hash',
      'lock_panic_hash',
    ]) {
      final bytes = await secrets.read(name);
      expect(bytes, isNotNull);
      expect(String.fromCharCodes(bytes!).contains('1234'), isFalse);
    }
  });

  test('bad PIN shapes and equal panic PIN are refused', () async {
    final lock = _service(MemoryKeyStore());
    expect(lock.configure(pin: '12'), throwsArgumentError);
    expect(lock.configure(pin: 'abcd'), throwsArgumentError);
    expect(lock.configure(pin: '1234', panicPin: '1234'), throwsArgumentError);
    expect(lock.configure(pin: '1234', panicPin: '99'), throwsArgumentError);
    expect(lock.isConfigured, isFalse);
  });

  test('3 wrong PINs start a wait that grows, and a wait blocks even the right PIN',
      () async {
    final clock = _Clock();
    final lock = _service(MemoryKeyStore(), clock: clock);
    await lock.configure(pin: '1234');

    expect((await lock.unlock('0001')).triesLeft, 2);
    expect((await lock.unlock('0002')).triesLeft, 1);
    final third = await lock.unlock('0003');
    expect(third.outcome, UnlockOutcome.wrong);
    expect(third.waitSeconds, 30);

    // During the wait the right PIN is not even checked.
    final blocked = await lock.unlock('1234');
    expect(blocked.outcome, UnlockOutcome.waiting);
    expect(blocked.waitSeconds, inInclusiveRange(1, 30));

    // After the wait, one more wrong PIN doubles it.
    clock.now = clock.now.add(const Duration(seconds: 31));
    final fourth = await lock.unlock('0004');
    expect(fourth.waitSeconds, 60);

    clock.now = clock.now.add(const Duration(seconds: 61));
    expect((await lock.unlock('0005')).waitSeconds, 120);

    // The right PIN after the wait works and clears the counter.
    clock.now = clock.now.add(const Duration(seconds: 121));
    expect((await lock.unlock('1234')).outcome, UnlockOutcome.ok);
    expect((await lock.unlock('0006')).triesLeft, 2);
  });

  test('the wait is capped at 15 minutes', () async {
    final clock = _Clock();
    final lock = _service(MemoryKeyStore(), clock: clock);
    await lock.configure(pin: '1234');
    var last = const UnlockResult(UnlockOutcome.wrong);
    for (var i = 0; i < 12; i++) {
      last = await lock.unlock('0000');
      clock.now = clock.now.add(const Duration(hours: 1));
    }
    expect(last.waitSeconds, 900);
  });

  test('the wait survives closing the app (a new service, same storage)',
      () async {
    final secrets = MemoryKeyStore();
    final clock = _Clock();
    final first = _service(secrets, clock: clock);
    await first.configure(pin: '1234');
    for (var i = 0; i < 3; i++) {
      await first.unlock('0000');
    }
    final second = _service(secrets, clock: clock);
    await second.load();
    expect((await second.unlock('1234')).outcome, UnlockOutcome.waiting);
  });

  test('the panic PIN wipes and looks like a normal unlock', () async {
    var wiped = 0;
    final log = UnlockLog(MemoryKeyValueStore());
    final lock = _service(
      MemoryKeyStore(),
      log: log,
      onPanic: () async => wiped++,
    );
    await lock.configure(pin: '1234', panicPin: '4321');

    final result = await lock.unlock('4321');
    expect(result.outcome, UnlockOutcome.panic);
    expect(result.unlocked, isTrue);
    expect(wiped, 1);
    // The log shows an ordinary success, so it does not give the panic away.
    expect(log.entries.single.success, isTrue);

    // The normal PIN still works afterwards and does not wipe.
    expect((await lock.unlock('1234')).outcome, UnlockOutcome.ok);
    expect(wiped, 1);
  });

  test('a failing wipe still looks like a normal unlock', () async {
    final lock = _service(
      MemoryKeyStore(),
      onPanic: () async => throw StateError('disk error'),
    );
    await lock.configure(pin: '1234', panicPin: '4321');
    expect((await lock.unlock('4321')).outcome, UnlockOutcome.panic);
  });

  test('every try is written to the log (only yes or no, never the PIN)',
      () async {
    final store = MemoryKeyValueStore();
    final log = UnlockLog(store);
    final lock = _service(MemoryKeyStore(), log: log);
    await lock.configure(pin: '1234');
    await lock.unlock('0000');
    await lock.unlock('1234');
    expect(log.entries.map((e) => e.success).toList(), [true, false]);
    final saved = jsonDecode((await store.read(UnlockLog.storageKey))!) as List;
    for (final item in saved) {
      expect((item as Map).keys.toSet(), {'t', 'ok'});
    }
  });

  test('lock() shows the lock again only when a PIN exists', () async {
    final lock = _service(MemoryKeyStore());
    lock.lock();
    expect(lock.isLocked, isFalse);

    await lock.configure(pin: '1234');
    lock.lock();
    expect(lock.isLocked, isTrue);
    await lock.unlock('1234');
    expect(lock.isLocked, isFalse);
  });

  test('isActive needs both a PIN and the switch', () async {
    final lock = _service(MemoryKeyStore());
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.appLock, true);
    expect(lock.isActive(settings), isFalse); // no PIN yet
    await lock.configure(pin: '1234');
    expect(lock.isActive(settings), isTrue);
    settings.setSwitch(ProtectionSwitch.appLock, false);
    expect(lock.isActive(settings), isFalse);
  });
}
