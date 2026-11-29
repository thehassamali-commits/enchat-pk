import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/verified_contacts.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/setting_widgets.dart';
import 'safety_code.dart';

enum _Check { notYet, matches, mismatch }

/// Screen 8: Safety code. Owner: Fawad.
///
/// Two friends compare this code in person. If it is the same on both
/// phones, nobody is secretly listening in between.
class SafetyCodeScreen extends StatefulWidget {
  const SafetyCodeScreen({super.key, this.handle});

  /// The other person's handle. When null, the router's `extra` is used.
  final String? handle;

  @override
  State<SafetyCodeScreen> createState() => _SafetyCodeScreenState();
}

class _SafetyCodeScreenState extends State<SafetyCodeScreen> {
  _Check _check = _Check.notYet;
  String _handle = 'friend';
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _handle = widget.handle ?? _fromRouter() ?? 'friend';
    // Remembered from last time? Then start as Verified.
    if (_contacts()?.isVerified(_handle) ?? false) _check = _Check.matches;
  }

  /// The saved list of verified friends, or null when the screen is shown
  /// without it (for example in a test).
  VerifiedContacts? _contacts() {
    try {
      return context.read<VerifiedContacts>();
    } catch (_) {
      return null;
    }
  }

  void _mark(_Check result) {
    setState(() => _check = result);
    _contacts()?.setVerified(_handle, result == _Check.matches);
  }

  String? _fromRouter() {
    try {
      final extra = GoRouterState.of(context).extra;
      return extra is String ? extra : null;
    } catch (_) {
      // No router above this screen (for example in a test).
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = SafetyCode.between('you', _handle);

    return Scaffold(
      appBar: AppBar(title: const Text('Safety code')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoBanner(
            kind: BannerKind.info,
            text: 'Compare this code with @$_handle in person. If both '
                'phones show the same numbers, nobody is listening in between.',
          ),
          const SizedBox(height: 16),
          Semantics(
            label: 'Safety code: ${code.groups.join(', ')}',
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 2.4,
                  children: [
                    for (final group in code.groups)
                      Center(
                        child: Text(
                          group,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const InfoBanner(
            kind: BannerKind.warn,
            text: 'Demo code. In chunk 4 this becomes a fingerprint of the '
                'real encryption keys of both phones.',
          ),
          const SizedBox(height: 16),
          if (_check == _Check.matches)
            InfoBanner(
              kind: BannerKind.success,
              text: 'Verified. @$_handle is the person you met.',
            ),
          if (_check == _Check.mismatch)
            const InfoBanner(
              kind: BannerKind.danger,
              text: 'The codes are different. Do not send private messages. '
                  'Meet again and connect again.',
            ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Codes match, mark as verified',
            onPressed: () => _mark(_Check.matches),
          ),
          const SizedBox(height: 10),
          DangerButton(
            label: 'Codes do not match',
            onPressed: () => _mark(_Check.mismatch),
          ),
        ],
      ),
    );
  }
}
