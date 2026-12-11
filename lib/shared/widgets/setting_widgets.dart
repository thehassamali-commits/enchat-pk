import 'package:material_ui/material_ui.dart';

import '../../app/glass.dart';
import '../../app/theme.dart';
import 'info_card.dart';

/// Small grey capital heading above a group of settings.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

/// A glass rounded box that holds several rows with thin lines between.
class SettingGroup extends StatelessWidget {
  const SettingGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(height: 1, color: context.line));
      rows.add(children[i]);
    }
    return DecoratedBox(
      decoration: glassDecoration(context, radius: 18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          type: MaterialType.transparency,
          child: Column(children: rows),
        ),
      ),
    );
  }
}

/// One row with an icon, a title, a plain-words description and a switch.
/// The whole row can be tapped, and it is taller than 48 dp.
class SettingSwitchRow extends StatelessWidget {
  const SettingSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      secondary: IconBadge(icon: icon),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        description,
        style: TextStyle(fontSize: 14, color: AppColors.muted),
      ),
    );
  }
}

enum BannerKind { success, warn, danger, info }

/// A coloured message box: success (green), warn (yellow), danger (red),
/// info (blue).
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.kind, required this.text});

  final BannerKind kind;
  final String text;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (kind) {
      BannerKind.success => (
          AppColors.successSoft,
          AppColors.success,
          Icons.check_circle_outline,
        ),
      BannerKind.warn => (
          AppColors.warnSoft,
          AppColors.warn,
          Icons.warning_amber_rounded,
        ),
      BannerKind.danger => (
          AppColors.dangerSoft,
          AppColors.danger,
          Icons.error_outline,
        ),
      BannerKind.info => (
          AppColors.primarySoft,
          AppColors.primary,
          Icons.info_outline,
        ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: foreground,
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
