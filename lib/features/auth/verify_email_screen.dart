import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/auth/auth_repository.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/setting_widgets.dart';
import '../../app/glass.dart';

/// Shown after sign up when the server needs the emailed code.
/// Owner: Hassam.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static final RegExp _digits = RegExp(r'^\d{6,10}$');

  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  String? _check(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter the code from your email';
    if (!_digits.hasMatch(text)) return 'The code is only numbers';
    return null;
  }

  Future<void> _verify() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = context.read<AuthRepository>();
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await repo.verifyEmailCode(email: widget.email, code: _code.text);
      if (!mounted) return;
      context.go('/chats');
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
        _error = 'Could not reach the server. Check your connection.';
      });
    }
  }

  Future<void> _resend() async {
    final repo = context.read<AuthRepository>();
    setState(() {
      _error = null;
      _info = null;
    });
    try {
      await repo.resendEmailCode(widget.email);
      if (!mounted) return;
      setState(() => _info = 'A new code was sent. Check your email.');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not send the code. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Check your email',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  'We sent a code to ${widget.email}. '
                  'Type it here to finish creating your account.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 16),
                const InfoBanner(
                  kind: BannerKind.info,
                  key: Key('spam-hint'),
                  text: 'Did not get it? Check your Spam or Junk folder. '
                      'If it is there, tap "Not spam" so the next ones '
                      'reach your inbox.',
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Code from the email',
                  controller: _code,
                  keyboardType: TextInputType.number,
                  validator: _check,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  InfoBanner(kind: BannerKind.danger, text: _error!),
                ],
                if (_info != null) ...[
                  const SizedBox(height: 16),
                  InfoBanner(kind: BannerKind.success, text: _info!),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Verify',
                  loading: _busy,
                  onPressed: _verify,
                ),
                const SizedBox(height: 12),
                SecondaryButton(label: 'Send a new code', onPressed: _resend),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Use a different email',
                  onPressed: () => context.go('/auth'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
