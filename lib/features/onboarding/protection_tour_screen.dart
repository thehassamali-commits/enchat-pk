import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_prefs.dart';
import '../../app/theme.dart';
import '../../core/auth/auth_repository.dart';
import '../auth/after_sign_in.dart';
import '../../core/lock/app_lock_service.dart';
import '../../shared/widgets/app_buttons.dart';
import '../protection/pin_setup_screen.dart';
import '../protection/protection_settings.dart';
import '../../app/glass.dart';

class _TourPage {
  const _TourPage({
    required this.icon,
    required this.title,
    required this.what,
    required this.when,
    this.which,
  });

  final IconData icon;
  final String title;

  /// What the protection does, in plain words.
  final String what;

  /// When it is worth turning on.
  final String when;

  /// The switch on this page. Null for the first and last page.
  final ProtectionSwitch? which;
}

const List<_TourPage> _pages = [
  _TourPage(
    icon: Icons.shield_outlined,
    title: 'Welcome to Enchat',
    what: 'Your chats are private and locked on your phone. Take one minute '
        'to choose the protections you want. Nothing is on until you turn it '
        'on, and you can change everything later in the Protection tab.',
    when: 'You can skip this and come back any time.',
  ),
  _TourPage(
    icon: Icons.groups_outlined,
    title: 'Meet to connect only',
    what: 'Only people who scan your code in person can connect with you. '
        'Searching for you and friend requests stop working.',
    when: 'Turn it on if you only want to chat with people you meet.',
    which: ProtectionSwitch.meetToConnectOnly,
  ),
  _TourPage(
    icon: Icons.visibility_off_outlined,
    title: 'Block screenshots',
    what: 'Screenshots and screen recording show black. The app also looks '
        'blank in the list of recent apps.',
    when: 'Turn it on if other people sometimes use or look at your phone.',
    which: ProtectionSwitch.blockScreenshots,
  ),
  _TourPage(
    icon: Icons.blur_on,
    title: 'Hide chats when idle',
    what: 'After 10 seconds without a touch the app blurs. Touch and hold the '
        'screen to show it again.',
    when: 'Turn it on if you read chats where people can see your screen.',
    which: ProtectionSwitch.hideChatsWhenIdle,
  ),
  _TourPage(
    icon: Icons.keyboard_outlined,
    title: 'Private keyboard',
    what: 'The keyboard gives no suggestions and does not learn from what you '
        'type.',
    when: 'Turn it on so your words are not remembered by the keyboard.',
    which: ProtectionSwitch.privateKeyboard,
  ),
  _TourPage(
    icon: Icons.lock_outline,
    title: 'App lock with panic PIN',
    what: 'The app asks for your 4 digit PIN when you come back to it. A '
        'second secret PIN (the panic PIN) erases the keys on this phone and '
        'shows an empty app.',
    when: 'Turn it on to keep your chats safe if you lose your phone or are '
        'forced to open it.',
    which: ProtectionSwitch.appLock,
  ),
  _TourPage(
    icon: Icons.history,
    title: 'Unlock attempt log',
    what: 'Keeps a list of every try to open the app, with the time and '
        'whether the PIN was right. You see it in Settings.',
    when: 'Turn it on to find out if somebody tried to get in.',
    which: ProtectionSwitch.unlockLog,
  ),
  _TourPage(
    icon: Icons.check_circle_outline,
    title: 'You are ready',
    what: 'That is all. Everything you turned on is saved on this phone.',
    when: 'Change any of it later in the Protection tab.',
  ),
];

/// The guide shown once, the first time the app is opened. It explains each
/// protection and lets the person turn it on. Every page has a Skip button.
/// Owner: Hassam.
class ProtectionTourScreen extends StatefulWidget {
  const ProtectionTourScreen({super.key});

  @override
  State<ProtectionTourScreen> createState() => _ProtectionTourScreenState();
}

class _ProtectionTourScreenState extends State<ProtectionTourScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  T? _find<T>() {
    try {
      return context.read<T>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _finish() async {
    final prefs = _find<AppPrefs>();
    final auth = _find<AuthRepository>();
    final signedIn = auth?.isSignedIn ?? false;
    await prefs?.markTourDone();
    if (!mounted) return;
    final target = signedIn ? await routeAfterSignIn(auth!) : '/welcome';
    if (!mounted) return;
    context.go(target);
  }

  void _next() {
    if (_index >= _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _back() {
    if (_index == 0) return;
    _controller.previousPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _toggle(ProtectionSwitch which, bool on) async {
    final settings = context.read<ProtectionSettings>();
    settings.setSwitch(which, on);
    if (which != ProtectionSwitch.appLock || !on) return;
    // The lock needs a PIN. If the person backs out, the switch goes Off.
    final lock = _find<AppLockService?>();
    if (lock == null || lock.isConfigured) return;
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const PinSetupScreen(mode: PinSetupMode.create),
      ),
    );
    if (done != true) settings.setSwitch(ProtectionSwitch.appLock, false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<ProtectionSettings>();
    final last = _index == _pages.length - 1;

    return GlassScaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: TextButton(
                  key: const ValueKey('tour-skip'),
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  final which = page.which;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            page.icon,
                            size: 44,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          page.what,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.when,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.muted,
                          ),
                        ),
                        if (which != null) ...[
                          const SizedBox(height: 24),
                          DecoratedBox(
                            decoration: glassDecoration(context, radius: 18),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Material(
                                type: MaterialType.transparency,
                                child: SwitchListTile(
                                  key: ValueKey('tour-switch-${which.name}'),
                                  title: const Text('Turn on'),
                                  value: settings.isOn(which),
                                  onChanged: (on) => _toggle(which, on),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  Container(
                    width: i == _index ? 18 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _index ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_index > 0) ...[
                    Expanded(
                      child: SecondaryButton(label: 'Back', onPressed: _back),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: last ? 'Start using Enchat' : 'Next',
                      onPressed: _next,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
