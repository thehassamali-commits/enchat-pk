import 'package:enchat_pk/core/lock/screen_guard.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGuard implements ScreenGuard {
  final List<bool> calls = [];

  @override
  Future<void> setSecure(bool on) async => calls.add(on);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pk.enchat/screen');

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('the secure window follows the "Block screenshots" switch', () {
    final settings = ProtectionSettings(); // starts in the Private preset
    final guard = _FakeGuard();
    final blocker = ScreenBlocker(settings: settings, guard: guard);

    expect(guard.calls, [true]);

    settings.setSwitch(ProtectionSwitch.blockScreenshots, false);
    settings.setSwitch(ProtectionSwitch.blockScreenshots, true);
    expect(guard.calls, [true, false, true]);

    // Other switches do not call the guard again.
    settings.setSwitch(ProtectionSwitch.unlockLog, false);
    expect(guard.calls, [true, false, true]);

    blocker.dispose();
    settings.setSwitch(ProtectionSwitch.blockScreenshots, false);
    expect(guard.calls, [true, false, true]);
  });

  test('the channel call sends the right message to Android', () async {
    final received = <MethodCall>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      received.add(call);
      return null;
    });
    await ChannelScreenGuard().setSecure(true);
    expect(received.single.method, 'setSecure');
    expect(received.single.arguments, {'on': true});
  });

  test('without Android the channel call is ignored, not a crash', () async {
    // No handler is set here, so the call fails with MissingPluginException.
    await ChannelScreenGuard().setSecure(true);
  });
}
