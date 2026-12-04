import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/lock/app_lock_service.dart';
import 'pin_pad.dart';

/// The PIN entry used by the Splash screen and by the lock that appears when
/// you come back to the app. Owner: Abdullah.
///
/// It only shows things. Whether a PIN is right, how many tries are left and
/// how long to wait are decided by [AppLockService]. The panic PIN calls
/// [onUnlocked] exactly like the normal PIN: nothing on screen gives it away.
class PinLockPanel extends StatefulWidget {
  const PinLockPanel({
    super.key,
    required this.lock,
    required this.onUnlocked,
    this.title = 'Enter your PIN',
  });

  final AppLockService lock;
  final VoidCallback onUnlocked;
  final String title;

  @override
  State<PinLockPanel> createState() => _PinLockPanelState();
}

class _PinLockPanelState extends State<PinLockPanel> {
  static const int _pinLength = 4;

  String _pin = '';
  String _message = '';
  bool _checking = false;
  int _waitLeft = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _waiting => _waitLeft > 0;

  void _startWait(int seconds, {required String prefix}) {
    _timer?.cancel();
    _waitLeft = seconds;
    _message = '$prefix Wait $_waitLeft s.';
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _waitLeft--;
        if (_waitLeft <= 0) {
          _waitLeft = 0;
          _message = '';
          timer.cancel();
        } else {
          _message = '$prefix Wait $_waitLeft s.';
        }
      });
    });
  }

  Future<void> _onDigit(String digit) async {
    if (_checking || _waiting || _pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _message = '';
    });
    if (_pin.length < _pinLength) return;

    _checking = true;
    final result = await widget.lock.unlock(_pin);
    if (!mounted) return;
    _checking = false;

    if (result.unlocked) {
      widget.onUnlocked();
      return;
    }
    setState(() {
      _pin = '';
      switch (result.outcome) {
        case UnlockOutcome.waiting:
          _startWait(result.waitSeconds, prefix: 'Too many wrong PINs.');
        case UnlockOutcome.wrong:
          if (result.waitSeconds > 0) {
            _startWait(result.waitSeconds, prefix: 'Wrong PIN.');
          } else {
            final left = result.triesLeft;
            _message = 'Wrong PIN. $left ${left == 1 ? 'try' : 'tries'} '
                'left before a wait.';
          }
        case UnlockOutcome.ok:
        case UnlockOutcome.panic:
          break;
      }
    });
  }

  void _onBackspace() {
    if (_checking || _waiting || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _message = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shield_outlined,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Enchat PK',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Private chats that follow your rules',
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 36),
            Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              label: '${_pin.length} of $_pinLength digits entered',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _pinLength; i++)
                    Container(
                      width: 16,
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length ? Colors.white : null,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  _message,
                  key: const ValueKey('lock-message'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
            PinPad(onDigit: _onDigit, onBackspace: _onBackspace),
          ],
        ),
      ),
    );
  }
}
