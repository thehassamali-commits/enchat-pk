import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_prefs.dart';
import '../../app/theme.dart';
import '../../core/auth/auth_repository.dart';
import '../../core/format.dart';
import '../../core/lock/panic_wiper.dart';
import '../../core/lock/unlock_log.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/setting_widgets.dart';
import '../../shared/widgets/user_avatar.dart';
import '../protection/protection_settings.dart';
import 'unlock_attempt.dart';

/// Screen 10: Profile and sessions. Owner: Fawad.
///
/// The name and email come from the signed-in account. The unlock attempts are
/// the real list kept by the app lock. Without them (demo mode, tests) the
/// screen shows demo values.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  T? _find<T>(BuildContext context, {bool watch = false}) {
    try {
      return watch ? context.watch<T>() : context.read<T>();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _logOut(BuildContext context) async {
    final repo = context.read<AuthRepository>();
    final ok = await _confirm(
      context,
      title: 'Log out?',
      message: 'You will need to log in again on this phone.',
      action: 'Log out',
    );
    if (!ok) return;
    await repo.logOut();
    if (!context.mounted) return;
    context.go('/auth?mode=login');
  }

  Future<void> _erase(BuildContext context) async {
    final wiper = _find<PanicWiper?>(context);
    final ok = await _confirm(
      context,
      title: 'Erase all chats on this phone?',
      message: 'This deletes the secret key that opens your chats from this '
          'phone and signs you out. Old messages can never be read here '
          'again. This cannot be undone.',
      action: 'Erase',
    );
    if (!ok || !context.mounted) return;
    if (wiper == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to erase in demo mode.')),
      );
      return;
    }
    await wiper.wipe();
    if (!context.mounted) return;
    context.go('/welcome');
  }

  List<Widget> _attemptTiles(
    UnlockLog? log,
    ProtectionSettings? settings,
  ) {
    if (log == null) {
      // Demo mode.
      return [
        for (final attempt in demoUnlockAttempts)
          _attemptTile(
            when: attempt.when,
            result: attempt.result,
            success: attempt.success,
          ),
      ];
    }
    if (settings != null && !settings.isOn(ProtectionSwitch.unlockLog)) {
      return const [
        ListTile(
          leading: Icon(Icons.history_toggle_off),
          title: Text('The log is off'),
          subtitle: Text('Turn on "Unlock attempt log" in Protection.'),
        ),
      ];
    }
    if (log.entries.isEmpty) {
      return const [
        ListTile(
          leading: Icon(Icons.history),
          title: Text('No tries recorded yet'),
        ),
      ];
    }
    return [
      for (final entry in log.entries.take(6))
        _attemptTile(
          when: formatWhen(entry.at),
          result: entry.success ? 'Correct PIN' : 'Wrong PIN',
          success: entry.success,
        ),
    ];
  }

  Widget _attemptTile({
    required String when,
    required String result,
    required bool success,
  }) {
    return ListTile(
      leading: Icon(
        success ? Icons.check_circle_outline : Icons.warning_amber_rounded,
        color: success ? AppColors.success : AppColors.danger,
      ),
      title: Text(when),
      subtitle: Text(
        result,
        style: TextStyle(color: success ? AppColors.muted : AppColors.danger),
      ),
    );
  }

  Widget _themeRow(AppPrefs prefs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.dark_mode_outlined),
              SizedBox(width: 16),
              Text('Theme', style: TextStyle(fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppThemeMode>(
              key: const ValueKey('theme-mode'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment<AppThemeMode>(
                  value: AppThemeMode.system,
                  label: Text('Phone'),
                ),
                ButtonSegment<AppThemeMode>(
                  value: AppThemeMode.light,
                  label: Text('Light'),
                ),
                ButtonSegment<AppThemeMode>(
                  value: AppThemeMode.dark,
                  label: Text('Dark'),
                ),
              ],
              selected: {prefs.themeMode},
              onSelectionChanged: (selection) =>
                  prefs.setThemeMode(selection.first),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = _find<AuthRepository>(context);
    final handle = auth?.handle;
    final email = auth?.email;
    final log = _find<UnlockLog?>(context, watch: true);
    final settings = _find<ProtectionSettings>(context, watch: true);
    final prefs = _find<AppPrefs>(context, watch: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  UserAvatar(handle: handle ?? '?', radius: 34),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          handle == null ? 'Not signed in' : '@$handle',
                          key: const ValueKey('profile-handle'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email ?? '',
                          key: const ValueKey('profile-email'),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (prefs != null) ...[
              const SectionLabel('Appearance'),
              SettingGroup(children: [_themeRow(prefs)]),
            ],
            const SectionLabel('Privacy and security'),
            SettingGroup(
              children: [
                ListTile(
                  key: const ValueKey('open-protection'),
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('Protection Center'),
                  subtitle: const Text('Lock, screenshots, idle blur'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/protection'),
                ),
              ],
            ),
            const SectionLabel('Unlock attempts'),
            SettingGroup(children: _attemptTiles(log, settings)),
            const SectionLabel('Devices'),
            const SettingGroup(
              children: [
                ListTile(
                  leading: Icon(Icons.smartphone_outlined),
                  title: Text('This phone'),
                  trailing: Text('Active now'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            DangerButton(
              label: 'Log out everywhere',
              onPressed: () => _logOut(context),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Erase all chats on this phone',
              onPressed: () => _erase(context),
            ),
          ],
        ),
      ),
    );
  }
}
