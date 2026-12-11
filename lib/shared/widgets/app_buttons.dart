import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass.dart';
import '../../app/motion.dart';
import '../../app/theme.dart';

const double _buttonHeight = 52;
const TextStyle _buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

BorderRadius get _radius => BorderRadius.circular(16);

/// The main action on a screen: brand gradient with a soft coloured shadow.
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
    final enabled = onPressed != null && !loading;
    return Pressable(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled ? brandGradient : null,
          color: enabled ? null : AppColors.switchOff,
          borderRadius: _radius,
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: _radius,
            onTap: enabled
                ? () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  }
                : null,
            child: SizedBox(
              height: _buttonHeight,
              width: double.infinity,
              child: Center(
                child: loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        label,
                        style: _buttonText.copyWith(
                          color: enabled ? Colors.white : Colors.white70,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A calmer action: a glass button.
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
    final enabled = onPressed != null;
    return Pressable(
      child: DecoratedBox(
        decoration: glassDecoration(context, radius: 16),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: _radius,
            onTap: enabled
                ? () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  }
                : null,
            child: SizedBox(
              height: _buttonHeight,
              width: double.infinity,
              child: Center(
                child: Text(
                  label,
                  style: _buttonText.copyWith(
                    color: enabled ? AppColors.text : AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
    return Pressable(
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(_buttonHeight),
          shape: RoundedRectangleBorder(borderRadius: _radius),
          textStyle: _buttonText,
          backgroundColor: AppColors.dangerSoft,
          foregroundColor: AppColors.danger,
        ),
        child: Text(label),
      ),
    );
  }
}
