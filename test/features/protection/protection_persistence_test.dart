import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('first run keeps the Private preset', () async {
    final settings = ProtectionSettings(store: MemoryKeyValueStore());
    await settings.load();
    expect(settings.currentPreset, ProtectionPreset.privateMode);
  });

  test('a changed switch is still changed after a restart', () async {
    final store = MemoryKeyValueStore();
    final first = ProtectionSettings(store: store)
      ..setSwitch(ProtectionSwitch.appLock, true);
    await Future<void>.delayed(Duration.zero); // let the save finish

    final second = ProtectionSettings(store: store);
    await second.load();
    expect(second.isOn(ProtectionSwitch.appLock), isTrue);
    expect(second.isOn(ProtectionSwitch.meetToConnectOnly), isTrue);
    expect(second.currentPreset, first.currentPreset);
  });

  test('a preset is saved too', () async {
    final store = MemoryKeyValueStore();
    ProtectionSettings(store: store).applyPreset(ProtectionPreset.everyday);
    await Future<void>.delayed(Duration.zero);

    final again = ProtectionSettings(store: store);
    await again.load();
    expect(again.currentPreset, ProtectionPreset.everyday);
  });

  test('turning everything Off is remembered (not mistaken for "nothing saved")',
      () async {
    final store = MemoryKeyValueStore();
    final s = ProtectionSettings(store: store);
    for (final which in ProtectionSwitch.values) {
      s.setSwitch(which, false);
    }
    await Future<void>.delayed(Duration.zero);

    final again = ProtectionSettings(store: store);
    await again.load();
    for (final which in ProtectionSwitch.values) {
      expect(again.isOn(which), isFalse, reason: which.name);
    }
  });

  test('broken saved data is ignored', () async {
    final store = MemoryKeyValueStore();
    await store.write(ProtectionSettings.storageKey, '{{ nope');
    final s = ProtectionSettings(store: store);
    await s.load();
    expect(s.currentPreset, ProtectionPreset.privateMode);
  });
}
