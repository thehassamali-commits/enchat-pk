import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/lock/app_lock_service.dart';
import '../../shared/widgets/setting_widgets.dart';
import 'pin_setup_screen.dart';
import 'protection_settings.dart';

class _SwitchInfo {
  const _SwitchInfo(this.icon, this.title, this.description);

  final IconData icon;
  final String title;
  final String description;
}

const Map<ProtectionSwitch, _SwitchInfo> _info = {
  ProtectionSwitch.meetToConnectOnly: _SwitchInfo(
    Icons.groups_outlined,
    'Meet to connect only',
    'Only people who scan your code in person can message you.',
  ),
  ProtectionSwitch.blockScreenshots: _SwitchInfo(
    Icons.visibility_off_outlined,
    'Block screenshots',
    'Screenshots and screen recording show black, and the app is hidden in '
        'the app switcher.',
  ),
  ProtectionSwitch.hideChatsWhenIdle: _SwitchInfo(
    Icons.blur_on,
    'Hide chats when idle',
    'Blurs the app after 10 seconds without a touch. Touch and hold to show.',
  ),
  ProtectionSwitch.privateKeyboard: _SwitchInfo(
    Icons.keyboard_outlined,
    'Private keyboard',
    'No suggestions and no learning from what you type.',
  ),
  ProtectionSwitch.appLock: _SwitchInfo(
    Icons.lock_outline,
    'App lock with panic PIN',
    'Asks for your PIN when you come back. A secret second PIN erases the '
        'keys on this phone and shows an empty app.',
  ),
  ProtectionSwitch.unlockLog: _SwitchInfo(
    Icons.history,
    'Unlock attempt log',
    'Keeps a list of every try to open the app.',
  ),
};

/// Screen 9: Protection Center. Owner: Fawad.
class ProtectionCenterScreen extends StatelessWidget {
  const ProtectionCenterScreen({super.key});

  String _levelText(ProtectionPreset? preset) {
    switch (preset) {
      case ProtectionPreset.everyday:
        return 'Everyday: light protection. Strangers cannot message you.';
      case ProtectionPreset.privateMode:
        return 'Private: a good balance. Your chats are hidden from strangers '
            'and screenshots are blocked.';
      case ProtectionPreset.maximum:
        return 'Maximum: every protection is on. The app locks and hides chats.';
      case null:
        return 'Custom: you chose your own mix of switches.';
    }
  }

  /// The app lock service, or null in demo mode and in tests.
  /// [watch] is true only while building; inside button callbacks it must be
  /// false (Provider forbids listening there).
  AppLockService? _lock(BuildContext context, {bool watch = false}) {
    try {
      return watch
          ? context.watch<AppLockService?>()
          : context.read<AppLockService?>();
    } catch (_) {
      return null;
    }
  }

  Future<bool?> _openSetup(BuildContext context, PinSetupMode mode) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => PinSetupScreen(mode: mode)),
    );
  }

  /// "App lock" needs a PIN. Turning it On without one opens the PIN setup,
  /// and if the person backs out the switch goes back to Off. Turning it Off
  /// asks for the current PIN first, so a stranger holding an unlocked phone
  /// cannot just switch the lock off.
  Future<void> _toggleLock(
    BuildContext context,
    ProtectionSettings settings,
    bool on,
  ) async {
    final lock = _lock(context);
    if (lock == null || !lock.isConfigured) {
      settings.setSwitch(ProtectionSwitch.appLock, on);
      if (on) await _ensurePin(context, settings);
      return;
    }
    if (on) {
      settings.setSwitch(ProtectionSwitch.appLock, true);
      return;
    }
    final ok = await _openSetup(context, PinSetupMode.verify);
    if (ok == true) settings.setSwitch(ProtectionSwitch.appLock, false);
  }

  Future<void> _ensurePin(
    BuildContext context,
    ProtectionSettings settings,
  ) async {
    final lock = _lock(context);
    if (lock == null || lock.isConfigured) return;
    final done = await _openSetup(context, PinSetupMode.create);
    if (done != true) settings.setSwitch(ProtectionSwitch.appLock, false);
  }

  Widget _row(
    BuildContext context,
    ProtectionSettings settings,
    ProtectionSwitch which,
  ) {
    final info = _info[which]!;
    return SettingSwitchRow(
      icon: info.icon,
      title: info.title,
      description: info.description,
      value: settings.isOn(which),
      onChanged: (on) => which == ProtectionSwitch.appLock
          ? _toggleLock(context, settings, on)
          : settings.setSwitch(which, on),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<ProtectionSettings>();
    final preset = settings.currentPreset;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Protection',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ProtectionPreset>(
                emptySelectionAllowed: true,
                segments: const [
                  ButtonSegment<ProtectionPreset>(
                    value: ProtectionPreset.everyday,
                    label: Text('Everyday'),
                  ),
                  ButtonSegment<ProtectionPreset>(
                    value: ProtectionPreset.privateMode,
                    label: Text('Private'),
                  ),
                  ButtonSegment<ProtectionPreset>(
                    value: ProtectionPreset.maximum,
                    label: Text('Maximum'),
                  ),
                ],
                selected: preset == null
                    ? <ProtectionPreset>{}
                    : <ProtectionPreset>{preset},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    settings.applyPreset(selection.first);
                    if (settings.isOn(ProtectionSwitch.appLock)) {
                      _ensurePin(context, settings);
                    }
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            InfoBanner(
              kind: preset == null ? BannerKind.info : BannerKind.success,
              text: _levelText(preset),
            ),
            const SectionLabel('Who can reach you'),
            SettingGroup(
              children: [_row(context, settings, ProtectionSwitch.meetToConnectOnly)],
            ),
            const SectionLabel('On this phone'),
            SettingGroup(
              children: [
                _row(context, settings, ProtectionSwitch.blockScreenshots),
                _row(context, settings, ProtectionSwitch.hideChatsWhenIdle),
                _row(context, settings, ProtectionSwitch.privateKeyboard),
                _row(context, settings, ProtectionSwitch.appLock),
                if (_lock(context, watch: true)?.isConfigured ?? false)
                  ListTile(
                    key: const ValueKey('change-pin'),
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('Change PIN or panic PIN'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openSetup(context, PinSetupMode.change),
                  ),
              ],
            ),
            const SectionLabel('Activity'),
            SettingGroup(
              children: [_row(context, settings, ProtectionSwitch.unlockLog)],
            ),
            const SizedBox(height: 16),
            const InfoBanner(
              kind: BannerKind.warn,
              text: 'What this cannot stop: someone photographing your screen '
                  'with another camera.',
            ),
          ],
        ),
      ),
    );
  }
}
