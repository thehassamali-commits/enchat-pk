import 'package:material_ui/material_ui.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;

/// All the colours of one look. There is a light one and a dark one.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.primary,
    required this.primarySoft,
    required this.text,
    required this.muted,
    required this.border,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
    required this.warn,
    required this.warnSoft,
    required this.chatBg,
    required this.switchOff,
    required this.bubbleMine,
    required this.bubbleTheirs,
  });

  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color primary;
  final Color primarySoft;
  final Color text;
  final Color muted;
  final Color border;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;
  final Color warn;
  final Color warnSoft;
  final Color chatBg;
  final Color switchOff;
  final Color bubbleMine;
  final Color bubbleTheirs;

  /// Colours copied from the Figma file "Enchat PK - App Screens v2".
  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF4F6FB),
    surface: Color(0xFFFFFFFF),
    primary: Color(0xFF2563EB),
    primarySoft: Color(0xFFE8EEFD),
    text: Color(0xFF0F172A),
    muted: Color(0xFF5B6578),
    border: Color(0xFFE2E8F0),
    success: Color(0xFF047857),
    successSoft: Color(0xFFDCFCE7),
    danger: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFDECEC),
    warn: Color(0xFF92400E),
    warnSoft: Color(0xFFFEF3C7),
    chatBg: Color(0xFFE9EEF9),
    switchOff: Color(0xFFCBD5E1),
    bubbleMine: Color(0xFF2563EB),
    bubbleTheirs: Color(0xFFFFFFFF),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0B1220),
    surface: Color(0xFF131C2E),
    primary: Color(0xFF3B82F6),
    primarySoft: Color(0xFF1B2B4D),
    text: Color(0xFFE6EAF2),
    muted: Color(0xFF9AA6BA),
    border: Color(0xFF243049),
    success: Color(0xFF34D399),
    successSoft: Color(0xFF0F2E26),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF3A1717),
    warn: Color(0xFFFBBF24),
    warnSoft: Color(0xFF35290B),
    chatBg: Color(0xFF0E1627),
    switchOff: Color(0xFF3A465C),
    bubbleMine: Color(0xFF2B5FCC),
    bubbleTheirs: Color(0xFF1B2538),
  );
}

/// The colours the screens use. They follow the look that is switched on
/// (light or dark). [ThemeHost] calls [use] when the look changes and then
/// rebuilds the app.
class AppColors {
  static AppPalette _p = AppPalette.light;

  static void use(AppPalette palette) => _p = palette;

  static Color get bg => _p.bg;
  static Color get surface => _p.surface;
  static Color get primary => _p.primary;
  static Color get primarySoft => _p.primarySoft;
  static Color get text => _p.text;
  static Color get muted => _p.muted;
  static Color get border => _p.border;
  static Color get success => _p.success;
  static Color get successSoft => _p.successSoft;
  static Color get danger => _p.danger;
  static Color get dangerSoft => _p.dangerSoft;
  static Color get warn => _p.warn;
  static Color get warnSoft => _p.warnSoft;
  static Color get chatBg => _p.chatBg;
  static Color get switchOff => _p.switchOff;
  static Color get bubbleMine => _p.bubbleMine;
  static Color get bubbleTheirs => _p.bubbleTheirs;
}

ThemeData buildTheme([AppPalette palette = AppPalette.light]) {
  final scheme = ColorScheme.fromSeed(
    seedColor: palette.primary,
    brightness: palette.brightness,
  ).copyWith(
    primary: palette.primary,
    surface: palette.surface,
    onSurface: palette.text,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.bg,
    dividerColor: palette.border,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.bg,
      foregroundColor: palette.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      indicatorColor: palette.primarySoft,
    ),
    dialogTheme: DialogThemeData(backgroundColor: palette.surface),
    // The slide transition keeps the old screen visible while the new one
    // comes in, so no black window shows through between two screens.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
