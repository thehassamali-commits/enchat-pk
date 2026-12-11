import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/validators.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/setting_widgets.dart';
import '../../app/glass.dart';

/// Shown once after the first Google sign in: the person picks the handle
/// friends will use to find them. Owner: Hassam.
class ChooseHandleScreen extends StatefulWidget {
  const ChooseHandleScreen({super.key});

  @override
  State<ChooseHandleScreen> createState() => _ChooseHandleScreenState();
}

class _ChooseHandleScreenState extends State<ChooseHandleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _handle = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _handleError;

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = context.read<AuthRepository>();
    setState(() {
      _busy = true;
      _error = null;
      _handleError = null;
    });
    try {
      final free = await repo.handleAvailable(_handle.text);
      if (!free) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _handleError = 'That handle is taken. Try another.';
        });
        return;
      }
      await repo.chooseHandle(_handle.text);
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
        _error = 'Could not reach the server. Check your connection and try again.';
      });
    }
  }

  Future<void> _logOut() async {
    final repo = context.read<AuthRepository>();
    await repo.logOut();
    if (!mounted) return;
    context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final email = context.read<AuthRepository>().email;
    return PopScope(
      // Going back would skip the step: use "Log out" instead.
      canPop: false,
      child: GlassScaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose your handle',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    email == null
                        ? 'This is how friends find you.'
                        : 'Signed in as $email. This is how friends find you.',
                  ),
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Handle',
                    controller: _handle,
                    helper: 'Small letters, numbers, . or _  (you pick it once)',
                    errorText: _handleError,
                    validator: Validators.handle,
                    onChanged: (_) {
                      if (_handleError != null) {
                        setState(() => _handleError = null);
                      }
                    },
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    InfoBanner(kind: BannerKind.danger, text: _error!),
                  ],
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Continue',
                    loading: _busy,
                    onPressed: _save,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      key: const ValueKey('choose-handle-logout'),
                      onPressed: _logOut,
                      child: const Text('Log out'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
