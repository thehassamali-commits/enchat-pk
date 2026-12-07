import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('in the real app every protection starts Off', () async {
    final settings = ProtectionSettings(
      store: MemoryKeyValueStore(),
      startOff: true,
    );
    await settings.load();
    expect(settings.allOff, isTrue);
    expect(settings.currentPreset, isNull);
  });

  test('what the person turned on is kept for next time', () async {
    final store = MemoryKeyValueStore();
    final first = ProtectionSettings(store: store, startOff: true);
    first.setSwitch(ProtectionSwitch.blockScreenshots, true);
    await Future<void>.delayed(Duration.zero);

    final second = ProtectionSettings(store: store, startOff: true);
    await second.load();
    expect(second.isOn(ProtectionSwitch.blockScreenshots), isTrue);
    expect(second.isOn(ProtectionSwitch.appLock), isFalse);
  });
}
