import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/auth/auth_repository.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/setting_widgets.dart';
import 'unlock_attempt.dart';

/// Screen 10: Profile and sessions. Owner: Fawad.
/// The name, email and attempts are demo values until real data arrives.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
    final ok = await _confirm(
      context,
      title: 'Erase all chats on this phone?',
      message: 'This cannot be undone.',
      action: 'Erase',
    );
    if (!ok || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nothing to erase yet. Chats arrive soon.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Me',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primarySoft,
                    child: Text(
                      'HA',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '@hassam',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'hassam@example.com',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SectionLabel('Unlock attempts'),
            SettingGroup(
              children: [
                for (final attempt in demoUnlockAttempts)
                  ListTile(
                    leading: Icon(
                      attempt.success
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_rounded,
                      color:
                          attempt.success ? AppColors.success : AppColors.danger,
                    ),
                    title: Text(attempt.when),
                    subtitle: Text(
                      attempt.result,
                      style: TextStyle(
                        color: attempt.success
                            ? AppColors.muted
                            : AppColors.danger,
                      ),
                    ),
                  ),
              ],
            ),
            const SectionLabel('Appearance and devices'),
            const SettingGroup(
              children: [
                ListTile(
                  leading: Icon(Icons.dark_mode_outlined),
                  title: Text('Theme'),
                  trailing: Text('Light'),
                ),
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
