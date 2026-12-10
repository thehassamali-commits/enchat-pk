import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_prefs.dart';
import '../../app/theme.dart';
import '../../core/account/account_repository.dart';
import '../../core/auth/auth_repository.dart';
import '../../core/format.dart';
import '../../core/lock/panic_wiper.dart';
import '../../core/lock/unlock_log.dart';
import '../../core/notifications/push_service.dart';
import '../../core/social/social_repository.dart';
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
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _avatarUrl;
  bool _hasPicture = false;
  bool _discoverable = true;
  bool _loaded = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _loadAccount();
  }

  /// Loads my picture and the "Let people find me" switch. Errors are
  /// ignored: the screen just shows the defaults.
  Future<void> _loadAccount() async {
    final account = _find<AccountRepository>(context);
    final social = _find<SocialRepository>(context);
    final meetOnly = _find<ProtectionSettings>(context)
            ?.isOn(ProtectionSwitch.meetToConnectOnly) ??
        false;
    try {
      final url = await account?.avatarUrl();
      if (mounted && url != null) {
        setState(() {
          _avatarUrl = url;
          _hasPicture = true;
        });
      }
    } catch (_) {}
    if (social == null) return;
    try {
      var on = await social.discoverable();
      // "Meet to connect only" means nobody finds me by search.
      if (meetOnly && on) {
        await social.setDiscoverable(false);
        on = false;
      }
      if (mounted) setState(() => _discoverable = on);
    } on SocialFailure {
      // Keep the default.
    }
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _changePhoto() async {
    final account = _find<AccountRepository>(context);
    final picker = _find<PhotoPicker>(context);
    if (account == null || picker == null || _busy) return;
    try {
      final bytes = await picker.pick();
      if (bytes == null || !mounted) return;
      setState(() => _busy = true);
      final url = await account.uploadAvatar(bytes);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _avatarUrl = url;
        _hasPicture = true;
      });
    } on AccountFailure catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _say(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _say('Could not open your pictures.');
    }
  }

  Future<void> _removePhoto() async {
    final account = _find<AccountRepository>(context);
    if (account == null || _busy) return;
    setState(() => _busy = true);
    try {
      await account.removeAvatar();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _avatarUrl = null;
        _hasPicture = false;
      });
    } on AccountFailure catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _say(e.message);
    }
  }

  Future<void> _setDiscoverable(bool on) async {
    final social = _find<SocialRepository>(context);
    if (social == null) return;
    final before = _discoverable;
    setState(() => _discoverable = on);
    try {
      await social.setDiscoverable(on);
    } on SocialFailure catch (e) {
      if (!mounted) return;
      setState(() => _discoverable = before);
      _say(e.message);
    }
  }

  /// Deletes the account for good, after the person types DELETE.
  Future<void> _deleteAccount(BuildContext context) async {
    final account = _find<AccountRepository>(context);
    final wiper = _find<PanicWiper?>(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (ok != true || !context.mounted) return;
    if (account == null) {
      _say('Nothing to delete in demo mode.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _find<PushService>(context)?.forget();
      await account.deleteAccount();
    } on AccountFailure catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _say(e.message);
      return;
    }
    // The account is gone: also forget the secret key on this phone.
    await wiper?.wipe();
    if (!context.mounted) return;
    context.go('/welcome');
  }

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
    if (!ok || !context.mounted) return;
    final push = _find<PushService>(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final router = GoRouter.of(context);
    // Show a spinner while we sign out, so the person knows it is working
    // and does not tap again.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    try {
      // Stop notifications for this account on this phone first (but never
      // wait more than a few seconds for the network).
      if (push != null) {
        await push.forget().timeout(const Duration(seconds: 4), onTimeout: () {});
      }
      await repo.logOut();
    } finally {
      navigator.pop();
    }
    router.go('/auth?mode=login');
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
    final push = _find<PushService>(context, watch: true);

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
                  GestureDetector(
                    key: const ValueKey('avatar-tap'),
                    onTap: _changePhoto,
                    child: Stack(
                      children: [
                        UserAvatar(
                          handle: handle ?? '?',
                          imageUrl: _avatarUrl,
                          radius: 34,
                        ),
                        if (_find<PhotoPicker>(context) != null)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: CircleAvatar(
                              radius: 11,
                              backgroundColor: AppColors.primary,
                              child: const Icon(
                                Icons.camera_alt,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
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
            if (_find<AccountRepository>(context) != null ||
                _find<SocialRepository>(context) != null ||
                push != null) ...[
              const SectionLabel('Profile'),
              SettingGroup(
                children: [
                  if (_find<PhotoPicker>(context) != null)
                    ListTile(
                      key: const ValueKey('change-photo'),
                      leading: const Icon(Icons.photo_camera_outlined),
                      title: const Text('Change profile picture'),
                      subtitle: const Text('Your friends can see it.'),
                      trailing: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: _changePhoto,
                    ),
                  if (_hasPicture)
                    ListTile(
                      key: const ValueKey('remove-photo'),
                      leading: const Icon(Icons.hide_image_outlined),
                      title: const Text('Remove profile picture'),
                      onTap: _removePhoto,
                    ),
                  if (_find<SocialRepository>(context) != null)
                    SwitchListTile(
                      key: const ValueKey('discoverable-switch'),
                      secondary: const Icon(Icons.person_search_outlined),
                      title: const Text('Let people find me'),
                      subtitle: const Text(
                        'People can find you by handle or email and send a '
                        'friend request.',
                      ),
                      value: _discoverable,
                      onChanged: _setDiscoverable,
                    ),
                  if (push != null && push.available)
                    SwitchListTile(
                      key: const ValueKey('notifications-switch'),
                      secondary: const Icon(Icons.notifications_none),
                      title: const Text('Notifications'),
                      subtitle: const Text(
                        'Tell me about new messages and friend requests. '
                        'The message itself is never shown.',
                      ),
                      value: push.enabled,
                      onChanged: push.setEnabled,
                    ),
                ],
              ),
            ],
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
            const SizedBox(height: 12),
            DangerButton(
              label: 'Delete my account',
              onPressed: _busy ? null : () => _deleteAccount(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks the person to type DELETE before the account is erased.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _field.text.trim() == 'DELETE';
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This erases your account, your chats and every message in them, '
            'for you AND for your friends. It cannot be undone.',
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('delete-confirm-field'),
            controller: _field,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Type DELETE to confirm',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const ValueKey('delete-confirm'),
          onPressed: ready ? () => Navigator.of(context).pop(true) : null,
          child: Text(
            'Delete forever',
            style: TextStyle(color: ready ? AppColors.danger : null),
          ),
        ),
      ],
    );
  }
}
