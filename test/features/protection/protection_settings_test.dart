import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts on the Private preset', () {
    final settings = ProtectionSettings();
    expect(settings.currentPreset, ProtectionPreset.privateMode);
    expect(settings.isOn(ProtectionSwitch.meetToConnectOnly), isTrue);
    expect(settings.isOn(ProtectionSwitch.blockScreenshots), isTrue);
    expect(settings.isOn(ProtectionSwitch.hideChatsWhenIdle), isFalse);
    expect(settings.isOn(ProtectionSwitch.appLock), isFalse);
  });

  group('every switch works On and Off', () {
    for (final which in ProtectionSwitch.values) {
      test('${which.name} can be turned On and Off', () {
        final settings = ProtectionSettings();
        settings.setSwitch(which, true);
        expect(settings.isOn(which), isTrue);
        settings.setSwitch(which, false);
        expect(settings.isOn(which), isFalse);
      });
    }
  });

  test('Everyday turns on only Meet to connect and Private keyboard', () {
    final settings = ProtectionSettings()
      ..applyPreset(ProtectionPreset.everyday);
    for (final which in ProtectionSwitch.values) {
      final shouldBeOn = which == ProtectionSwitch.meetToConnectOnly ||
          which == ProtectionSwitch.privateKeyboard;
      expect(settings.isOn(which), shouldBeOn, reason: which.name);
    }
    expect(settings.currentPreset, ProtectionPreset.everyday);
  });

  test('Maximum turns every switch on', () {
    final settings = ProtectionSettings()
      ..applyPreset(ProtectionPreset.maximum);
    for (final which in ProtectionSwitch.values) {
      expect(settings.isOn(which), isTrue, reason: which.name);
    }
    expect(settings.currentPreset, ProtectionPreset.maximum);
  });

  test('changing one switch after a preset gives Custom (null)', () {
    final settings = ProtectionSettings()
      ..setSwitch(ProtectionSwitch.hideChatsWhenIdle, true);
    expect(settings.currentPreset, isNull);
  });

  test('listeners are told when a switch changes, and only then', () {
    final settings = ProtectionSettings();
    var calls = 0;
    settings.addListener(() => calls++);

    settings.setSwitch(ProtectionSwitch.appLock, true);
    expect(calls, 1);

    settings.setSwitch(ProtectionSwitch.appLock, true); // no real change
    expect(calls, 1);
  });
}
