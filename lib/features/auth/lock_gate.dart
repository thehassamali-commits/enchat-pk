import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/lock/app_lock_service.dart';
import '../protection/protection_settings.dart';
import 'pin_lock_panel.dart';

/// Wraps the whole app and adds three protections. Owner: Abdullah.
///
///  1. **App lock when you come back.** If the app was in the background for
///     longer than [grace], the PIN screen covers the app again.
///  2. **Privacy cover.** While the app is not in front (recent-apps view), the
///     screen is covered, so chats cannot be seen there.
///  3. **Hide chats when idle.** After [idleAfter] without a touch the app is
///     blurred. Touch and hold to show it again.
class LockGate extends StatefulWidget {
  const LockGate({
    super.key,
    required this.lock,
    required this.settings,
    required this.child,
    this.grace = const Duration(seconds: 15),
    this.idleAfter = const Duration(seconds: 10),
    this.clock,
  });

  final AppLockService? lock;
  final ProtectionSettings settings;
  final Widget child;

  /// How long the app may be away before the PIN is asked again.
  final Duration grace;

  /// How long without a touch before "Hide chats when idle" blurs the app.
  final Duration idleAfter;

  final DateTime Function()? clock;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  AppLifecycleState? _state;
  DateTime? _leftAt;
  bool _idleHidden = false;
  Timer? _idleTimer;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  bool get _lockActive {
    final lock = widget.lock;
    return lock != null && lock.isActive(widget.settings);
  }

  bool get _hideWhenIdle =>
      widget.settings.isOn(ProtectionSwitch.hideChatsWhenIdle);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.lock?.addListener(_refresh);
    widget.settings.addListener(_onSettings);
    _restartIdle();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.lock?.removeListener(_refresh);
    widget.settings.removeListener(_onSettings);
    _idleTimer?.cancel();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onSettings() {
    if (!_hideWhenIdle) {
      _idleTimer?.cancel();
      _idleHidden = false;
    } else {
      _restartIdle();
    }
    _refresh();
  }

  void _restartIdle() {
    _idleTimer?.cancel();
    if (!_hideWhenIdle || _idleHidden) return;
    _idleTimer = Timer(widget.idleAfter, () {
      if (mounted) setState(() => _idleHidden = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _state = state);
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _leftAt ??= _now();
      case AppLifecycleState.resumed:
        final left = _leftAt;
        _leftAt = null;
        if (left != null && _lockActive && _now().difference(left) >= widget.grace) {
          widget.lock?.lock();
          _idleHidden = false;
        }
        _restartIdle();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  bool get _covered =>
      _state != null &&
      _state != AppLifecycleState.resumed &&
      (_lockActive || _hideWhenIdle);

  @override
  Widget build(BuildContext context) {
    final lock = widget.lock;
    final locked = lock != null && lock.isLocked && _lockActive;

    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _restartIdle(),
          onPointerMove: (_) => _restartIdle(),
          child: widget.child,
        ),
        if (_idleHidden && !locked)
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('idle-cover'),
              behavior: HitTestBehavior.opaque,
              onLongPress: () {
                setState(() => _idleHidden = false);
                _restartIdle();
              },
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: const ColoredBox(
                    color: Color(0xB3000000),
                    child: Center(
                      child: Material(
                        type: MaterialType.transparency,
                        child: Text(
                          'Hidden. Touch and hold to show.',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_covered)
          const Positioned.fill(
            child: ColoredBox(
              key: ValueKey('privacy-cover'),
              color: AppColors.primary,
              child: Center(
                child: Icon(Icons.shield_outlined, size: 72, color: Colors.white),
              ),
            ),
          ),
        if (locked)
          Positioned.fill(
            child: Scaffold(
              key: const ValueKey('lock-overlay'),
              backgroundColor: AppColors.primary,
              body: SafeArea(
                child: PinLockPanel(
                  lock: lock,
                  title: 'Enter your PIN to continue',
                  onUnlocked: () {
                    // AppLockService has already marked itself unlocked.
                    _refresh();
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}
