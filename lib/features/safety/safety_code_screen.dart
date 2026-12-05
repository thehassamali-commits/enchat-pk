import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/crypto/e2ee_service.dart';
import '../../core/models/conversation.dart';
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
  String? _conversationId;
  SafetyKeys? _keys;
  Future<SafetyInfo>? _info;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final extra = _extra();
    if (extra is Conversation) {
      _handle = widget.handle ?? extra.handle;
      _conversationId = extra.id;
    } else {
      _handle = widget.handle ?? (extra is String ? extra : null) ?? 'friend';
    }
    _keys = _safetyKeys();
    if (_keys != null && _conversationId != null) {
      _info = _keys!.safetyInfo(_conversationId!);
    }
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

  /// The real key service, or null in demo mode and in tests.
  SafetyKeys? _safetyKeys() {
    try {
      return context.read<SafetyKeys?>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _mark(_Check result) async {
    setState(() => _check = result);
    _contacts()?.setVerified(_handle, result == _Check.matches);
    final id = _conversationId;
    if (result == _Check.matches && _keys != null && id != null) {
      try {
        await _keys!.trustCurrentPeerKey(id);
        if (!mounted) return;
        setState(() => _info = _keys!.safetyInfo(id));
      } catch (_) {
        // The banner stays; the next visit to this screen tries again.
      }
    }
  }

  Object? _extra() {
    try {
      return GoRouterState.of(context).extra;
    } catch (_) {
      // No router above this screen (for example in a test).
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (info == null) return _scaffold(SafetyCode.between('you', _handle), real: false);
    return FutureBuilder<SafetyInfo>(
      future: info,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('Safety code')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError || !snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Safety code')),
            body: const Padding(
              padding: EdgeInsets.all(16),
              child: InfoBanner(
                kind: BannerKind.danger,
                text: 'The safety code is not available yet. Your friend may '
                    'not have opened the latest version of the app. Try again '
                    'later.',
              ),
            ),
          );
        }
        final data = snap.data!;
        return _scaffold(
          SafetyCode.fromDigest(data.digest),
          real: true,
          changed: data.changed,
        );
      },
    );
  }

  Widget _scaffold(SafetyCode code, {required bool real, bool changed = false}) {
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
          if (changed) ...[
            const InfoBanner(
              kind: BannerKind.danger,
              text: 'This code is NEW. Your friend\'s key changed (new phone, '
                  'or someone is in between). Compare it in person before you '
                  'trust it.',
            ),
            const SizedBox(height: 16),
          ],
          InfoBanner(
            kind: real ? BannerKind.success : BannerKind.warn,
            text: real
                ? 'This is the real code, made from the encryption keys of '
                    'both phones.'
                : 'Demo code. It is only real when the app runs with the '
                    'server.',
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
