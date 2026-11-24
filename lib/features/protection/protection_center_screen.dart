import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../shared/widgets/setting_widgets.dart';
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
    'Stops screenshots and hides the app in the app switcher.',
  ),
  ProtectionSwitch.hideChatsWhenIdle: _SwitchInfo(
    Icons.blur_on,
    'Hide chats when idle',
    'Blurs chats after 10 seconds. Hold to reveal.',
  ),
  ProtectionSwitch.privateKeyboard: _SwitchInfo(
    Icons.keyboard_outlined,
    'Private keyboard',
    'No suggestions and no learning from what you type.',
  ),
  ProtectionSwitch.appLock: _SwitchInfo(
    Icons.lock_outline,
    'App lock with panic PIN',
    'A secret second PIN erases chats and shows an empty app.',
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

  Widget _row(ProtectionSettings settings, ProtectionSwitch which) {
    final info = _info[which]!;
    return SettingSwitchRow(
      icon: info.icon,
      title: info.title,
      description: info.description,
      value: settings.isOn(which),
      onChanged: (on) => settings.setSwitch(which, on),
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
              children: [_row(settings, ProtectionSwitch.meetToConnectOnly)],
            ),
            const SectionLabel('On this phone'),
            SettingGroup(
              children: [
                _row(settings, ProtectionSwitch.blockScreenshots),
                _row(settings, ProtectionSwitch.hideChatsWhenIdle),
                _row(settings, ProtectionSwitch.privateKeyboard),
                _row(settings, ProtectionSwitch.appLock),
              ],
            ),
            const SectionLabel('Activity'),
            SettingGroup(
              children: [_row(settings, ProtectionSwitch.unlockLog)],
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
