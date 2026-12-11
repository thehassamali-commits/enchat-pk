import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/auth/auth_repository.dart';
import '../../app/app_prefs.dart';
import '../../core/lock/app_lock_service.dart';
import '../protection/protection_settings.dart';
import '../../app/glass.dart';
import '../../app/motion.dart';
import 'after_sign_in.dart';
import 'pin_lock_panel.dart';

/// Screen 1: Splash and lock. Owner: Abdullah.
///
/// When the app lock is really On (a PIN exists and the switch is On) the
/// person must enter the PIN. Otherwise the splash just moves on: to the chats
/// if somebody is signed in, to Welcome if not.
class SplashLockScreen extends StatefulWidget {
  const SplashLockScreen({super.key});

  @override
  State<SplashLockScreen> createState() => _SplashLockScreenState();
}

class _SplashLockScreenState extends State<SplashLockScreen> {
  AppLockService? _lock;
  bool _needsPin = false;
  bool _decided = false;

  T? _find<T>() {
    try {
      return context.read<T>();
    } catch (_) {
      // Not provided (demo parts, tests).
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    final lock = _find<AppLockService?>();
    final settings = _find<ProtectionSettings>();
    if (lock != null && settings != null && lock.isActive(settings)) {
      _lock = lock;
      _needsPin = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _next();
      });
    }
  }

  Future<void> _next() async {
    final auth = _find<AuthRepository>();
    final signedIn = auth?.isSignedIn ?? false;
    // The very first time the app is opened it shows the guide to the
    // protections (with a Skip button) before anything else.
    final prefs = _find<AppPrefs>();
    if (prefs != null && !prefs.tourDone) {
      context.go('/tour');
      return;
    }
    // A Google account that has not chosen a handle yet goes to that step.
    final target = signedIn ? await routeAfterSignIn(auth!) : '/welcome';
    if (!mounted) return;
    context.go(target);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: _needsPin
          ? SafeArea(child: PinLockPanel(lock: _lock!, onUnlocked: _next))
          : DecoratedBox(
              decoration: const BoxDecoration(gradient: brandGradient),
              child: const SafeArea(
                child: Center(
                  child: Floating(
                    child: Icon(
                      Icons.shield_outlined,
                      size: 72,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
