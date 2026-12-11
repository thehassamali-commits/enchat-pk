import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/glass.dart';
import '../../app/motion.dart';
import '../../app/theme.dart';

/// Full-screen glass overlay shown while somebody signs in: a turning ring
/// around a pulsing logo, status words that change every 1.8 seconds, and a
/// check mark that pops in when it worked.
class SignInOverlay extends StatefulWidget {
  const SignInOverlay({
    super.key,
    this.success = false,
    this.messages = const [
      'Signing you in...',
      'Checking your credentials...',
      'Syncing your chats...',
    ],
  });

  final bool success;
  final List<String> messages;

  @override
  State<SignInOverlay> createState() => _SignInOverlayState();
}

class _SignInOverlayState extends State<SignInOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    // One turn of the ring and one status message each take 1.8 seconds.
    duration: Duration(milliseconds: 1800 * widget.messages.length),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!Motion.off(context)) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Material(
      type: MaterialType.transparency,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: ColoredBox(
          color: dark ? const Color(0x80000814) : const Color(0x66FFFFFF),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!widget.success)
                        RotationTransition(
                          turns: _c.drive(
                            Tween<double>(
                              begin: 0,
                              end: widget.messages.length.toDouble(),
                            ),
                          ),
                          child: CustomPaint(
                            size: const Size(120, 120),
                            painter: _RingPainter(),
                          ),
                        ),
                      widget.success ? const _CheckPop() : const _Logo(),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final n = widget.messages.length;
                    final i = (_c.value * n).floor().clamp(0, n - 1).toInt();
                    final text = widget.success ? 'Welcome!' : widget.messages[i];
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        text,
                        key: ValueKey<String>(text),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Pulse(
      child: Container(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: brandGradient,
        ),
        child: const Icon(Icons.chat_bubble, color: Colors.white, size: 30),
      ),
    );
  }
}

class _CheckPop extends StatelessWidget {
  const _CheckPop();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.success,
        ),
        child: const Icon(Icons.check, color: Colors.white, size: 40),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [Color(0x002563EB), Color(0xFF2563EB), Color(0xFF8B5CF6)],
        stops: [0.0, 0.7, 1.0],
      ).createShader(rect);
    canvas.drawArc(rect.deflate(3), 0, 2 * math.pi, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
