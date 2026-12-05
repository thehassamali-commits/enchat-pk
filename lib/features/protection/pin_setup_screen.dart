import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/lock/app_lock_service.dart';
import '../auth/pin_pad.dart';

/// What the PIN screen is for.
enum PinSetupMode {
  /// First time: choose a PIN (and maybe a panic PIN).
  create,

  /// Change the PIN or the panic PIN. The current PIN is asked first.
  change,

  /// Only prove you know the current PIN (used before turning the lock Off).
  verify,
}

enum _Step { current, newPin, confirmNew, askPanic, panic, confirmPanic }

/// Set, change or check the app lock PIN. Owner: Fawad.
/// It pops `true` when it finished, and `false` or `null` if the person left.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, this.mode = PinSetupMode.create});

  final PinSetupMode mode;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  static const int _pinLength = 4;

  AppLockService? _lock;
  late _Step _step;
  String _pin = '';
  String _first = '';
  String _panicFirst = '';
  String _message = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _step = widget.mode == PinSetupMode.create ? _Step.newPin : _Step.current;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _lock = context.read<AppLockService?>();
    } catch (_) {
      _lock = null;
    }
  }

  String get _title {
    switch (_step) {
      case _Step.current:
        return 'Enter your current PIN';
      case _Step.newPin:
        return 'Choose a 4 digit PIN';
      case _Step.confirmNew:
        return 'Enter the PIN again';
      case _Step.askPanic:
        return 'Panic PIN (optional)';
      case _Step.panic:
        return 'Choose your panic PIN';
      case _Step.confirmPanic:
        return 'Enter the panic PIN again';
    }
  }

  bool get _showPad => _step != _Step.askPanic;

  void _onDigit(String digit) {
    if (_busy || _pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _message = '';
    });
    if (_pin.length == _pinLength) _submit();
  }

  void _onBackspace() {
    if (_busy || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _message = '';
    });
  }

  void _go(_Step step, {String message = ''}) {
    setState(() {
      _step = step;
      _pin = '';
      _message = message;
    });
  }

  Future<void> _submit() async {
    final lock = _lock;
    if (lock == null) return;
    final entered = _pin;
    switch (_step) {
      case _Step.current:
        _busy = true;
        final result = await lock.unlock(entered);
        _busy = false;
        if (!mounted) return;
        if (result.unlocked) {
          if (widget.mode == PinSetupMode.verify) {
            Navigator.of(context).pop(true);
          } else {
            _go(_Step.newPin);
          }
        } else if (result.outcome == UnlockOutcome.waiting ||
            result.waitSeconds > 0) {
          _go(_Step.current, message: 'Too many tries. Wait a little first.');
        } else {
          _go(_Step.current, message: 'Wrong PIN. Try again.');
        }
      case _Step.newPin:
        _first = entered;
        _go(_Step.confirmNew);
      case _Step.confirmNew:
        if (entered != _first) {
          _go(_Step.newPin, message: 'The PINs are different. Start again.');
        } else {
          _go(_Step.askPanic);
        }
      case _Step.askPanic:
        break;
      case _Step.panic:
        if (entered == _first) {
          _go(
            _Step.panic,
            message: 'The panic PIN must be different from your PIN.',
          );
        } else {
          _panicFirst = entered;
          _go(_Step.confirmPanic);
        }
      case _Step.confirmPanic:
        if (entered != _panicFirst) {
          _go(_Step.panic, message: 'The PINs are different. Start again.');
        } else {
          await _save(panic: entered);
        }
    }
  }

  Future<void> _save({String? panic}) async {
    final lock = _lock;
    if (lock == null) return;
    _busy = true;
    try {
      await lock.configure(pin: _first, panicPin: panic);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      if (!mounted) return;
      _go(_Step.newPin, message: '${e.message}');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = _lock;
    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          key: const ValueKey('pin-setup-close'),
          icon: const Icon(Icons.close),
          tooltip: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Center(
            child: lock == null ? _noLock() : _content(),
          ),
        ),
      ),
    );
  }

  Widget _noLock() {
    return const Padding(
      padding: EdgeInsets.only(top: 48),
      child: Text(
        'The app lock is not available in this build.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 16),
      ),
    );
  }

  Widget _content() {
    return Column(
      children: [
        const Icon(Icons.lock_outline, size: 48, color: Colors.white),
        const SizedBox(height: 12),
        Text(
          _title,
          key: const ValueKey('pin-setup-title'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        if (_showPad) ...[
          Row(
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
          SizedBox(
            height: 44,
            child: Center(
              child: Text(
                _message,
                key: const ValueKey('pin-setup-message'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
          PinPad(onDigit: _onDigit, onBackspace: _onBackspace),
          if (_step == _Step.newPin || _step == _Step.confirmNew)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'Do not use your birthday or 1234.',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
        ] else ...[
          const Text(
            'A panic PIN is a second, secret PIN. If someone forces you to '
            'open the app, enter it instead: the app erases the keys on this '
            'phone, signs you out and looks empty. It looks like a normal '
            'unlock.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 15),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('add-panic'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
              ),
              onPressed: () => _go(_Step.panic),
              child: const Text('Add a panic PIN'),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey('skip-panic'),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: _save,
            child: const Text('Skip for now'),
          ),
        ],
      ],
    );
  }
}
