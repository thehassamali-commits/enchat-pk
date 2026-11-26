import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/validators.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/setting_widgets.dart';
import '../protection/protection_settings.dart';

/// Screen 5: Meet to connect. Owner: Abdullah.
///
/// Two people connect only when they are together: one shows a code, the
/// other scans it. The real QR code and camera arrive in chunk 3, so this
/// screen shows a demo picture for now.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _handle = TextEditingController();

  /// 0 = My code, 1 = Scan.
  int _tab = 0;
  String? _doneMessage;

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  void _requestConnect() {
    if (!_formKey.currentState!.validate()) return;
    final handle = _handle.text.trim().toLowerCase();
    setState(() {
      _doneMessage = 'Request noted for @$handle. '
          'This is a demo: real connecting arrives in chunk 3.';
    });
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

  Widget _myCode() {
    return Column(
      children: [
        Container(
          key: const ValueKey('my-code'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: SizedBox(
            width: 220,
            height: 220,
            child: CustomPaint(painter: _DemoQrPainter(seed: 2026)),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Demo picture. Your real QR code is added in chunk 3.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _scan(bool meetOnly) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: AppColors.text,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(
            child: Icon(Icons.qr_code_scanner, color: Colors.white54, size: 72),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Camera scanning is added in chunk 3.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        if (meetOnly)
          const InfoBanner(
            kind: BannerKind.success,
            text: 'Meet to connect only is On. You can connect only by '
                'scanning a code. Change this in the Protection tab.',
          )
        else
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Or type their handle',
                  controller: _handle,
                  validator: Validators.handle,
                  helper: 'For example: ayesha',
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Request to connect',
                  onPressed: _requestConnect,
                ),
                if (_doneMessage != null) ...[
                  const SizedBox(height: 16),
                  InfoBanner(kind: BannerKind.success, text: _doneMessage!),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Draws a QR-looking picture. It is NOT a real code: the squares come from
/// a fixed random seed so it looks the same every time.
class _DemoQrPainter extends CustomPainter {
  _DemoQrPainter({required this.seed});

  final int seed;
  static const int _cells = 21;

  bool _inFinder(int x, int y) =>
      (x < 8 && y < 8) ||
      (x >= _cells - 8 && y < 8) ||
      (x < 8 && y >= _cells - 8);

  void _finder(Canvas canvas, int gx, int gy, double cell, Paint ink) {
    final outer = Rect.fromLTWH(gx * cell, gy * cell, 7 * cell, 7 * cell);
    canvas.drawRect(outer, ink);
    canvas.drawRect(outer.deflate(cell), Paint()..color = AppColors.surface);
    canvas.drawRect(
      Rect.fromLTWH((gx + 2) * cell, (gy + 2) * cell, 3 * cell, 3 * cell),
      ink,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _cells;
    final ink = Paint()..color = AppColors.text;
    final random = Random(seed);
    for (var y = 0; y < _cells; y++) {
      for (var x = 0; x < _cells; x++) {
        if (_inFinder(x, y)) continue;
        if (random.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), ink);
        }
      }
    }
    _finder(canvas, 0, 0, cell, ink);
    _finder(canvas, _cells - 7, 0, cell, ink);
    _finder(canvas, 0, _cells - 7, cell, ink);
  }

  @override
  bool shouldRepaint(covariant _DemoQrPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
