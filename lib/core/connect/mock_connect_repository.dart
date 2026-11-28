import 'dart:math';

import 'connect_payload.dart';
import 'connect_repository.dart';

/// Demo connecting, used when no Supabase keys are given. Nothing is saved.
class MockConnectRepository implements ConnectRepository {
  MockConnectRepository({
    this.delay = const Duration(milliseconds: 300),
    Random? random,
    DateTime Function()? clock,
  })  : _random = random ?? Random(),
        _clock = clock ?? DateTime.now;

  final Duration delay;
  final Random _random;
  final DateTime Function() _clock;
  String? _mine;

  @override
  Future<ConnectCode> createCode() async {
    await Future<void>.delayed(delay);
    final code = List.generate(
      10,
      (_) => _random.nextInt(16).toRadixString(16),
    ).join().toUpperCase();
    _mine = code;
    return ConnectCode(
      code: code,
      expiresAt: _clock().add(const Duration(minutes: 5)),
    );
  }

  @override
  Future<String> redeem(String code) async {
    await Future<void>.delayed(delay);
    final clean = ConnectPayload.parse(code);
    if (clean == null) {
      throw const ConnectFailure('That is not an enchat code.');
    }
    if (clean == _mine) {
      throw const ConnectFailure('That is your own code. Scan your friend\'s.');
    }
    return 'demo-connection';
  }
}
