import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Reads a provider if there is one, otherwise returns null. Some screens
/// work without every part (demo mode, tests), so a missing part is normal.
T? maybeRead<T>(BuildContext context) {
  try {
    return context.read<T>();
  } catch (_) {
    return null;
  }
}

/// Like [maybeRead], and also redraws the screen when the value changes.
T? maybeWatch<T>(BuildContext context) {
  try {
    return context.watch<T>();
  } catch (_) {
    return null;
  }
}
