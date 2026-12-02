import 'package:enchat_pk/core/lock/unlock_log.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('entries are newest first and are remembered', () async {
    final store = MemoryKeyValueStore();
    var minute = 0;
    final log = UnlockLog(
      store,
      clock: () => DateTime(2026, 12, 3, 10, minute++),
    );
    await log.record(success: true);
    await log.record(success: false);
    expect(log.entries.first.success, isFalse);

    final again = UnlockLog(store);
    await again.load();
    expect(again.entries.length, 2);
    expect(again.entries.first.success, isFalse);
    expect(again.entries.last.success, isTrue);
  });

  test('only the last entries are kept', () async {
    final log = UnlockLog(MemoryKeyValueStore(), maxEntries: 3);
    for (var i = 0; i < 5; i++) {
      await log.record(success: i.isEven);
    }
    expect(log.entries.length, 3);
  });

  test('broken saved data is ignored', () async {
    final store = MemoryKeyValueStore();
    await store.write(UnlockLog.storageKey, '{not json');
    final log = UnlockLog(store);
    await log.load();
    expect(log.entries, isEmpty);
  });
}
