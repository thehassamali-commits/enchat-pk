import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('memory store writes, reads and removes', () async {
    final store = MemoryKeyValueStore();
    expect(await store.read('a'), isNull);
    await store.write('a', '1');
    expect(await store.read('a'), '1');
    await store.write('a', '2');
    expect(await store.read('a'), '2');
    await store.remove('a');
    expect(await store.read('a'), isNull);
  });
}
