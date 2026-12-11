import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/auth/auth_repository.dart';
import '../../core/validators.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/sign_in_overlay.dart';
import '../../shared/widgets/setting_widgets.dart';
import 'after_sign_in.dart';
import '../../app/glass.dart';
import '../../app/motion.dart';

/// Screen 3: Sign up and Log in. Owner: Abdullah.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _handle = TextEditingController();

  bool _isLogin = false;
  bool _modeRead = false;
  StreamSubscription<void>? _googleSub;
  bool _busy = false;
  bool _success = false;

  /// Goes up after each failure: the button shakes once.
  int _shake = 0;
  String? _error;
  String? _handleError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The Welcome screen opens this screen as /auth or /auth?mode=login.
    if (!_modeRead) {
      _modeRead = true;
      final mode = GoRouterState.of(context).uri.queryParameters['mode'];
      _isLogin = mode == 'login';
      // The person comes back from Google through a link: then we move on.
      _googleSub = context
          .read<AuthRepository>()
          .googleSignedIn
          .listen((_) => _afterGoogle());
    }
  }

  @override
  void dispose() {
    _googleSub?.cancel();
    _email.dispose();
    _password.dispose();
    _handle.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repo = context.read<AuthRepository>();
    setState(() {
      _busy = true;
      _error = null;
      _handleError = null;
    });

    try {
      if (_isLogin) {
        await repo.logIn(email: _email.text, password: _password.text);
      } else {
        final free = await repo.handleAvailable(_handle.text);
        if (!free) {
          if (!mounted) return;
          setState(() {
            _busy = false;
            _shake++;
            _handleError = 'That handle is taken. Try another.';
          });
          return;
        }
        await repo.signUp(
          email: _email.text,
          password: _password.text,
          handle: _handle.text,
        );
      }
      if (!mounted) return;
      if (_isLogin || repo.isSignedIn) {
        // A check mark pops in before the chats open.
        final quick = Motion.off(context);
        setState(() => _success = true);
        if (!quick) await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        context.go('/chats');
      } else {
        // The server wants the emailed code first.
        context.go(_verifyPath());
      }
    } on EmailNotConfirmedFailure {
      if (!mounted) return;
      context.go(_verifyPath());
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _shake++;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _shake++;
        _error = 'Could not reach the server. Check your connection and try again.';
      });
    }
  }

  Future<void> _google() async {
    final repo = context.read<AuthRepository>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repo.signInWithGoogle();
      if (!mounted) return;
      setState(() => _busy = false);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not open Google. Check your connection and try again.';
      });
    }
  }

  Future<void> _afterGoogle() async {
    final repo = context.read<AuthRepository>();
    final target = await routeAfterSignIn(repo);
    if (!mounted) return;
    context.go(target);
  }

  String _verifyPath() =>
      '/verify?email=${Uri.encodeQueryComponent(_email.text.trim())}';

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      body: Stack(
        children: [
          SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isLogin ? 'Welcome back' : 'Create your account',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(value: false, label: Text('Sign up')),
                      ButtonSegment<bool>(value: true, label: Text('Log in')),
                    ],
                    selected: {_isLogin},
                    onSelectionChanged: (selection) => setState(() {
                      _isLogin = selection.first;
                      _error = null;
                      _handleError = null;
                    }),
                  ),
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Email',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Password',
                  controller: _password,
                  obscure: true,
                  helper: _isLogin ? null : 'At least 10 characters, with a number.',
                  validator:
                      _isLogin ? Validators.loginPassword : Validators.password,
                ),
                if (!_isLogin) ...[
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Handle (how friends find you)',
                    controller: _handle,
                    helper: 'Small letters, numbers, . or _',
                    errorText: _handleError,
                    validator: Validators.handle,
                    onChanged: (_) {
                      if (_handleError != null) {
                        setState(() => _handleError = null);
                      }
                    },
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  InfoBanner(kind: BannerKind.danger, text: _error!),
                ],
                const SizedBox(height: 24),
                Shake(
                  trigger: _shake,
                  child: PrimaryButton(
                    label: _isLogin ? 'Log in' : 'Create account',
                    loading: _busy,
                    onPressed: _submit,
                  ),
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Continue with Google',
                  onPressed: _busy ? null : _google,
                ),
                const SizedBox(height: 12),
                Text(
                  'We never see your messages. If you forget your password, '
                  'old chats cannot be recovered.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
          // Glass overlay while we sign in; it also blocks extra taps.
          if (_busy || _success)
            Positioned.fill(
              child: AbsorbPointer(
                child: SignInOverlay(
                  success: _success,
                  messages: _isLogin
                      ? const [
                          'Signing you in...',
                          'Checking your credentials...',
                          'Syncing your chats...',
                        ]
                      : const [
                          'Creating your account...',
                          'Checking your details...',
                          'Almost there...',
                        ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
