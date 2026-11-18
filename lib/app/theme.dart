import 'package:material_ui/material_ui.dart';

/// Colours copied from the Figma file "Enchat PK - App Screens v2".
class AppColors {
  static const Color bg = Color(0xFFF4F6FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF2563EB);
  static const Color primarySoft = Color(0xFFE8EEFD);
  static const Color text = Color(0xFF0F172A);
  static const Color muted = Color(0xFF5B6578);
  static const Color border = Color(0xFFE2E8F0);
  static const Color success = Color(0xFF047857);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFDECEC);
  static const Color warn = Color(0xFF92400E);
  static const Color warnSoft = Color(0xFFFEF3C7);
  static const Color chatBg = Color(0xFFE9EEF9);
  static const Color switchOff = Color(0xFFCBD5E1);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
    ),
  );
}
