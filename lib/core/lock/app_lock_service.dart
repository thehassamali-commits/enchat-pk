import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import '../../features/protection/protection_settings.dart';
import '../crypto/key_store.dart';
import 'unlock_log.dart';

/// What happened when a PIN was tried.
enum UnlockOutcome {
  /// Right PIN.
  ok,

  /// The secret panic PIN. It looks exactly like [ok] from outside: the data
  /// was already wiped.
  panic,

  /// Wrong PIN (see [UnlockResult.triesLeft] and [UnlockResult.waitSeconds]).
  wrong,

  /// Too many wrong PINs: the PIN was not even checked. Wait first.
  waiting,
}

class UnlockResult {
  const UnlockResult(this.outcome, {this.waitSeconds = 0, this.triesLeft = 0});

  final UnlockOutcome outcome;

  /// Seconds to wait before the next try (0 = no wait).
  final int waitSeconds;

  /// Tries left before a wait starts (only for [UnlockOutcome.wrong]).
  final int triesLeft;

  bool get unlocked =>
      outcome == UnlockOutcome.ok || outcome == UnlockOutcome.panic;
}

/// The app lock: a 4 digit PIN, an optional secret panic PIN, and the rules
/// for wrong guesses. Owner: Hassam.
///
/// How the PIN is kept (SEC-12/13):
///  * only a salted hash is stored (PBKDF2-HMAC-SHA256), in the phone's secure
///    storage; the PIN itself is never stored or logged;
///  * after 3 wrong PINs the app makes you wait: 30 s, then 60, 120, ... up to
///    15 minutes. The waiting time is stored too, so closing the app does not
///    reset it.
///
/// Honest limit: a 4 digit PIN has only 10 000 possibilities. The waiting time
/// and the secure storage are what protect it, not the hash.
class AppLockService extends ChangeNotifier {
  AppLockService({
    required this._secrets,
    this._log,
    bool Function()? shouldLog,
    this._onPanic,
    DateTime Function()? clock,
    this.iterations = 10000,
    Random? random,
  })  : _shouldLog = shouldLog ?? (() => true),
        _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const String _kSalt = 'lock_salt';
  static const String _kPin = 'lock_pin_hash';
  static const String _kPanic = 'lock_panic_hash';
  static const String _kFails = 'lock_fails';
  static const String _kUntil = 'lock_until_ms';

  /// Wrong PINs allowed before the first wait.
  static const int freeTries = 3;

  final KeyStore _secrets;
  final UnlockLog? _log;
  final bool Function() _shouldLog;
  final Future<void> Function()? _onPanic;
  final DateTime Function() _clock;
  final Random _random;

  /// PBKDF2 rounds. Tests use a small number to stay fast.
  final int iterations;

  bool _configured = false;
  bool _locked = false;

  /// True when a PIN has been set.
  bool get isConfigured => _configured;

  /// True while the lock screen must be shown (after the app came back from
  /// the background).
  bool get isLocked => _locked;

  /// The lock really protects the app: a PIN exists and the switch is On.
  bool isActive(ProtectionSettings settings) =>
      _configured && settings.isOn(ProtectionSwitch.appLock);

  static final RegExp _pinShape = RegExp(r'^\d{4}$');

  /// Checks (at startup) whether a PIN was set earlier.
  Future<void> load() async {
    final salt = await _secrets.read(_kSalt);
    final hash = await _secrets.read(_kPin);
    _configured = salt != null && hash != null && hash.isNotEmpty;
    notifyListeners();
  }

  Future<List<int>> _hash(String pin, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKeyFromPassword(password: pin, nonce: salt);
    return key.extractBytes();
  }

  bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  Future<int> _readInt(String name) async {
    final bytes = await _secrets.read(name);
    if (bytes == null) return 0;
    return int.tryParse(utf8.decode(bytes)) ?? 0;
  }

  Future<void> _writeInt(String name, int value) =>
      _secrets.write(name, utf8.encode('$value'));

  /// Sets the PIN (4 digits) and, optionally, a different secret panic PIN.
  /// Throws [ArgumentError] with a message that is safe to show.
  Future<void> configure({required String pin, String? panicPin}) async {
    if (!_pinShape.hasMatch(pin)) {
      throw ArgumentError('The PIN must be 4 digits.');
    }
    if (panicPin != null) {
      if (!_pinShape.hasMatch(panicPin)) {
        throw ArgumentError('The panic PIN must be 4 digits.');
      }
      if (panicPin == pin) {
        throw ArgumentError('The panic PIN must be different from your PIN.');
      }
    }
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    await _secrets.write(_kSalt, salt);
    await _secrets.write(_kPin, await _hash(pin, salt));
    await _secrets.write(
      _kPanic,
      panicPin == null ? <int>[] : await _hash(panicPin, salt),
    );
    await _writeInt(_kFails, 0);
    await _writeInt(_kUntil, 0);
    _configured = true;
    _locked = false;
    notifyListeners();
  }

  /// Shows the lock screen next time (the person left the app for a while).
  void lock() {
    if (!_configured || _locked) return;
    _locked = true;
    notifyListeners();
  }

  /// Tries a PIN. Never throws for a wrong PIN.
  Future<UnlockResult> unlock(String pin) async {
    final salt = await _secrets.read(_kSalt);
    final pinHash = await _secrets.read(_kPin);
    if (salt == null || pinHash == null || pinHash.isEmpty) {
      // No PIN set: nothing to check.
      _locked = false;
      notifyListeners();
      return const UnlockResult(UnlockOutcome.ok);
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    final until = await _readInt(_kUntil);
    if (until > nowMs) {
      return UnlockResult(
        UnlockOutcome.waiting,
        waitSeconds: ((until - nowMs) / 1000).ceil(),
      );
    }

    final attempt = await _hash(pin, salt);
    if (_same(attempt, pinHash)) {
      await _resetFails();
      await _record(true);
      _locked = false;
      notifyListeners();
      return const UnlockResult(UnlockOutcome.ok);
    }

    final panicHash = await _secrets.read(_kPanic);
    if (panicHash != null && panicHash.isNotEmpty && _same(attempt, panicHash)) {
      await _resetFails();
      // Logged like a normal unlock on purpose: the log must not reveal it.
      await _record(true);
      try {
        await _onPanic?.call();
      } catch (_) {
        // Even if part of the wipe failed, look like a normal unlock.
      }
      _locked = false;
      notifyListeners();
      return const UnlockResult(UnlockOutcome.panic);
    }

    final fails = await _readInt(_kFails) + 1;
    await _writeInt(_kFails, fails);
    await _record(false);
    if (fails < freeTries) {
      return UnlockResult(UnlockOutcome.wrong, triesLeft: freeTries - fails);
    }
    final steps = fails - freeTries;
    final seconds = steps >= 5 ? 900 : min(900, 30 * (1 << steps));
    await _writeInt(_kUntil, nowMs + seconds * 1000);
    return UnlockResult(UnlockOutcome.wrong, waitSeconds: seconds);
  }

  Future<void> _resetFails() async {
    await _writeInt(_kFails, 0);
    await _writeInt(_kUntil, 0);
  }

  Future<void> _record(bool success) async {
    if (!_shouldLog()) return;
    await _log?.record(success: success);
  }
}
