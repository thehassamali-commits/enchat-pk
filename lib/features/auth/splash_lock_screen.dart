import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'pin_checker.dart';
import 'pin_pad.dart';

/// Screen 1: Splash and lock. Owner: Abdullah.
class SplashLockScreen extends StatefulWidget {
  const SplashLockScreen({super.key, this.checker = const DemoPinChecker()});

  final PinChecker checker;

  @override
  State<SplashLockScreen> createState() => _SplashLockScreenState();
}

class _SplashLockScreenState extends State<SplashLockScreen> {
  static const int _pinLength = 4;

  String _pin = '';
  String? _error;
  bool _checking = false;

  Future<void> _onDigit(String digit) async {
    if (_checking || _pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length < _pinLength) return;

    _checking = true;
    final ok = await widget.checker.check(_pin);
    if (!mounted) return;
    if (ok) {
      context.go('/welcome');
    } else {
      setState(() {
        _pin = '';
        _error = 'Wrong PIN. Try again.';
        _checking = false;
      });
    }
  }

  void _onBackspace() {
    if (_checking || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: SingleChildScrollView(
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
                const Text(
                  'Enter your PIN',
                  style: TextStyle(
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
                  height: 36,
                  child: Center(
                    child: Text(
                      _error ?? '',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                PinPad(onDigit: _onDigit, onBackspace: _onBackspace),
                const SizedBox(height: 20),
                const Text(
                  'Demo PIN: 1234 (temporary)',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
