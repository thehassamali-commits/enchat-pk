import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/theme.dart';
import '../../core/connect/connect_payload.dart';
import '../../core/connect/connect_repository.dart';
import '../../core/format.dart';
import '../../core/ui_state.dart';
import '../../shared/state_views.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/setting_widgets.dart';
import '../protection/protection_settings.dart';
import 'qr_scanner_view.dart';

/// Builds the camera part of the Scan tab. Tests give a fake one.
typedef ScannerBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onCode,
);

/// Screen 5: Meet to connect. Owner: Abdullah.
///
/// Two people connect only when they are together: one shows a code, the
/// other scans it (or types it). The rules (one use, 5 minutes) are enforced
/// by the database, not by this screen.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key, this.scannerBuilder, this.onConnected});

  /// Replaces the real camera (used in tests).
  final ScannerBuilder? scannerBuilder;

  /// What to do after connecting. Default: go to the Chats tab.
  final void Function(BuildContext context)? onConnected;

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _typed = TextEditingController();

  /// 0 = My code, 1 = Scan.
  int _tab = 0;
  UiState<ConnectCode> _code = const UiLoading();
  bool _busy = false;
  String? _problem;
  Timer? _clock;

  // The camera sees the same QR many times a second. After a failed try we
  // ignore that same code for a few seconds, so we do not hammer the server.
  String? _lastTried;
  DateTime _lastTriedAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _makeCode();
    // Redraw now and then so "expired" appears by itself.
    _clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _typed.dispose();
    super.dispose();
  }

  Future<void> _makeCode() async {
    final repo = context.read<ConnectRepository>();
    if (_code is! UiLoading) setState(() => _code = const UiLoading());
    try {
      final made = await repo.createCode();
      if (!mounted) return;
      setState(() => _code = UiContent(made));
    } on ConnectFailure catch (e) {
      if (!mounted) return;
      setState(() => _code = UiError(e.message));
    }
  }

  Future<void> _redeem(String raw) async {
    if (_busy) return;
    final clean = ConnectPayload.parse(raw);
    if (clean == null) {
      // The camera sees a QR that is not ours. Say so once, do not spam.
      const text = 'That is not an enchat code.';
      if (_problem != text) setState(() => _problem = text);
      return;
    }
    final now = DateTime.now();
    if (clean == _lastTried &&
        now.difference(_lastTriedAt) < const Duration(seconds: 5)) {
      return;
    }
    _lastTried = clean;
    _lastTriedAt = now;
    final repo = context.read<ConnectRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await repo.redeem(clean);
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Connected! Your new chat is in Chats.')),
      );
      _typed.clear();
      final done = widget.onConnected;
      if (done != null) {
        done(context);
      } else {
        context.go('/chats');
      }
    } on ConnectFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = e.message;
      });
    }
  }

  void _submitTyped() {
    if (!_formKey.currentState!.validate()) return;
    _redeem(_typed.text);
  }

  @override
  Widget build(BuildContext context) {
    final meetOnly = context
        .watch<ProtectionSettings>()
        .isOn(ProtectionSwitch.meetToConnectOnly);

    return Scaffold(
      appBar: AppBar(title: const Text('Meet to connect')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const InfoBanner(
            kind: BannerKind.info,
            text: 'Connect only when you are together. '
                'Show your code, or scan theirs.',
          ),
          const SizedBox(height: 16),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.qr_code_2),
                label: Text('My code'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.qr_code_scanner),
                label: Text('Scan'),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (selection) =>
                setState(() => _tab = selection.first),
          ),
          const SizedBox(height: 20),
          if (_tab == 0) _myCode() else _scan(meetOnly),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ My code

  Widget _myCode() {
    return UiStateView<ConnectCode>(
      state: _code,
      onRetry: _makeCode,
      builder: (context, made) {
        final expired = made.isExpiredAt(DateTime.now());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                key: const ValueKey('my-code'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: expired
                    ? const SizedBox(
                        width: 220,
                        height: 220,
                        child: Center(
                          child: Text(
                            'This code expired.\nMake a new one.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : QrImageView(
                        data: ConnectPayload.encode(made.code),
                        size: 220,
                      ),
              ),
            ),
            const SizedBox(height: 12),
            if (!expired) ...[
              Text(
                '${made.code.substring(0, 5)} ${made.code.substring(5)}',
                key: const ValueKey('code-text'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Works once, until ${formatClock(made.expiresAt)}.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 16),
            const InfoBanner(
              kind: BannerKind.warn,
              text: 'Show this only to the person in front of you. '
                  'Anyone who scans it first can connect with you.',
            ),
            const SizedBox(height: 16),
            SecondaryButton(label: 'Make a new code', onPressed: _makeCode),
          ],
        );
      },
    );
  }

  // --------------------------------------------------------------- Scan

  Widget _scan(bool meetOnly) {
    final builder = widget.scannerBuilder ??
        (context, onCode) => QrScannerView(onCode: onCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 260,
            child: builder(context, _redeem),
          ),
        ),
        const SizedBox(height: 12),
        if (_busy)
          const Center(child: CircularProgressIndicator())
        else
          const Text(
            'Point the camera at your friend\'s code.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        if (_problem != null) ...[
          const SizedBox(height: 12),
          InfoBanner(kind: BannerKind.danger, text: _problem!),
        ],
        const SizedBox(height: 20),
        if (meetOnly)
          const InfoBanner(
            kind: BannerKind.success,
            text: 'Meet to connect only is On. On this phone you can connect '
                'only by scanning. Change this in the Protection tab.',
          )
        else
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Or type their code',
                  controller: _typed,
                  validator: (value) => ConnectPayload.parse(value ?? '') == null
                      ? 'Enter the 10 letters and digits of the code'
                      : null,
                  helper: 'For example: 3F9A0 C27B1',
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Connect',
                  loading: _busy,
                  onPressed: _busy ? null : _submitTyped,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
