import 'package:material_ui/material_ui.dart';

import 'app_prefs.dart';
import 'theme.dart';

/// Picks the light or dark look and rebuilds the whole app when it changes
/// (also when the phone itself switches to dark and the person chose
/// "Follow the phone"). Owner: Hassam.
class ThemeHost extends StatefulWidget {
  const ThemeHost({super.key, required this.prefs, required this.builder});

  final AppPrefs prefs;
  final Widget Function(BuildContext context, ThemeData theme) builder;

  @override
  State<ThemeHost> createState() => _ThemeHostState();
}

class _ThemeHostState extends State<ThemeHost> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.prefs.addListener(_changed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.prefs.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangePlatformBrightness() {
    if (widget.prefs.themeMode == AppThemeMode.system) _changed();
  }

  @override
  Widget build(BuildContext context) {
    final phone = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final dark = widget.prefs.isDark(phone);
    final palette = dark ? AppPalette.dark : AppPalette.light;
    AppColors.use(palette);
    // A new key makes every screen rebuild with the new colours.
    return KeyedSubtree(
      key: ValueKey<bool>(dark),
      child: widget.builder(context, buildTheme(palette)),
    );
  }
}
