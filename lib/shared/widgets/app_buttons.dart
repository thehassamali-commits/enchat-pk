import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

const Size _buttonSize = Size.fromHeight(52);
const TextStyle _buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

RoundedRectangleBorder _shape() =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

/// The main action on a screen (blue).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        shape: _shape(),
        textStyle: _buttonText,
      ),
      child: loading
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}

/// A calmer action (white with a blue outline).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: _buttonSize,
        shape: _shape(),
        textStyle: _buttonText,
      ),
      child: Text(label),
    );
  }
}

/// A risky action such as logging out or erasing (red).
class DangerButton extends StatelessWidget {
  const DangerButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        shape: _shape(),
        textStyle: _buttonText,
        backgroundColor: AppColors.dangerSoft,
        foregroundColor: AppColors.danger,
      ),
      child: Text(label),
    );
  }
}
