import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The glass look (light and dark). Owner: Hassam.
///
/// Rules that keep the app smooth:
///  * Real blur ([GlassPanel]) only on a few still surfaces: the floating
///    bars, the sign in overlay. Never inside a scrolling list.
///  * Lists use "fake glass" ([glassDecoration]): a see-through fill, a thin
///    border and a soft shine, with no blur.
///  * Dialogs, sheets and snack bars stay solid ([GlassColors.solid]).

/// The brand gradient (primary buttons, sent bubbles, selected items).
const LinearGradient brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2563EB), Color(0xFF6D5BFF)],
);

/// Colours of the glass look. Use them as `context.glassFill` etc.
extension GlassColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// See-through fill of a glass surface.
  Color get glassFill =>
      isDark ? const Color(0x14FFFFFF) : const Color(0x73FFFFFF);

  /// Thin bright edge of a glass surface.
  Color get glassBorder =>
      isDark ? const Color(0x26FFFFFF) : const Color(0xCCFFFFFF);

  /// Opaque colour for dialogs, bottom sheets, snack bars.
  Color get solid => AppColors.surface;

  Color get textColor => AppColors.text;
  Color get muted => AppColors.muted;

  /// Thin divider line.
  Color get line => isDark ? const Color(0x1FFFFFFF) : const Color(0x66FFFFFF);
}

/// A see-through "glass" box without blur (cheap, safe in lists).
BoxDecoration glassDecoration(
  BuildContext context, {
  double radius = 18,
  bool shadow = true,
  BorderRadius? borderRadius,
}) {
  final dark = context.isDark;
  return BoxDecoration(
    borderRadius: borderRadius ?? BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? const [Color(0x1FFFFFFF), Color(0x0AFFFFFF)]
          : const [Color(0xA6FFFFFF), Color(0x4DFFFFFF)],
    ),
    border: Border.all(color: context.glassBorder, width: dark ? 1 : 1.2),
    boxShadow: (!dark && shadow)
        ? [
            BoxShadow(
              color: const Color(0xFF0E5C6B).withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ]
        : null,
  );
}

class _AuroraScope extends InheritedWidget {
  const _AuroraScope({required super.child});

  @override
  bool updateShouldNotify(_AuroraScope oldWidget) => false;
}

/// The coloured backdrop: a gradient plus a few big soft colour blobs.
/// It never moves, so it is painted once.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final colors = dark
        ? const [Color(0xFF081020), Color(0xFF0C1A3A), Color(0xFF1A1446)]
        : const [Color(0xFFBFE6FA), Color(0xFFC9D8FF), Color(0xFFE0D2FF)];
    final blobs = dark
        ? <_Blob>[
            _Blob(const Alignment(-1.0, -0.9), 0.95, const Color(0xFF0EA5A5), 0.20),
            _Blob(const Alignment(1.0, -0.3), 1.0, const Color(0xFF4F46E5), 0.32),
            _Blob(const Alignment(-0.8, 0.9), 1.0, const Color(0xFF2563EB), 0.26),
            _Blob(const Alignment(1.0, 1.0), 0.8, const Color(0xFF7C3AED), 0.18),
          ]
        : <_Blob>[
            _Blob(const Alignment(-1.0, -0.9), 0.95, const Color(0xFF7FE0C0), 0.55),
            _Blob(const Alignment(1.0, -0.3), 1.0, const Color(0xFF5B8CFF), 0.45),
            _Blob(const Alignment(-0.8, 0.9), 1.0, const Color(0xFFB28CFF), 0.55),
            _Blob(const Alignment(1.0, 1.0), 0.8, const Color(0xFF59D6E8), 0.42),
          ];
    return RepaintBoundary(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.biggest.shortestSide;
              return Stack(
                fit: StackFit.expand,
                children: [
                  for (final b in blobs)
                    Align(
                      alignment: b.at,
                      child: Container(
                        width: side * b.size,
                        height: side * b.size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              b.color.withValues(alpha: b.alpha),
                              b.color.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Blob {
  const _Blob(this.at, this.size, this.color, this.alpha);

  final Alignment at;
  final double size;
  final Color color;
  final double alpha;
}

/// A [Scaffold] that sits on the aurora backdrop. Use it for every screen.
/// A screen inside another glass screen (the tabs) does not draw a second
/// backdrop. If [backgroundColor] is given the backdrop is skipped.
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.resizeToAvoidBottomInset,
    this.backgroundColor,
  });

  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool extendBody;
  final bool extendBodyBehindAppBar;
  final bool? resizeToAvoidBottomInset;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final scoped = context.getInheritedWidgetOfExactType<_AuroraScope>() != null;
    final scaffold = Scaffold(
      backgroundColor: backgroundColor ?? Colors.transparent,
      appBar: appBar,
      body: body,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: bottomNavigationBar,
      extendBody: extendBody,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );
    if (backgroundColor != null || scoped) return scaffold;
    return Stack(
      fit: StackFit.expand,
      children: [
        const AuroraBackground(),
        _AuroraScope(child: scaffold),
      ],
    );
  }
}

/// Real frosted glass (blurs what is behind it). Only for a few still
/// surfaces: the bottom bar, the message bar, the sign in overlay.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.sigma = 18,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double sigma;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            padding: padding,
            decoration: glassDecoration(context, radius: radius, shadow: false),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A glass card for lists and screens (no blur).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.radius = 18,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: glassDecoration(context, radius: radius),
      child: child,
    );
  }
}
