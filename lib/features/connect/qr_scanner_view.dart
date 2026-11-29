import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/theme.dart';

/// The live camera that reads QR codes. Owner: Abdullah.
///
/// This is the ONLY file that knows about the camera package. If the package
/// changes, only this file needs fixing. Tests do not use it (a test phone has
/// no camera); they pass a fake scanner to the Connect screen instead.
class QrScannerView extends StatelessWidget {
  const QrScannerView({super.key, required this.onCode});

  /// Called with the text of every QR code the camera sees.
  final ValueChanged<String> onCode;

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final value = barcode.rawValue;
          if (value != null) {
            onCode(value);
            break;
          }
        }
      },
      // The optional third argument keeps this working in old and new versions
      // of the package.
      errorBuilder: (context, error, [child]) => const _CameraProblem(),
    );
  }
}

class _CameraProblem extends StatelessWidget {
  const _CameraProblem();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.text,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'The camera is not available. Allow camera access for enchat.pk '
            'in your phone settings, or type the code below.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      ),
    );
  }
}
