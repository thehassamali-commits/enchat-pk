/// A problem the screen can show to the person in plain words.
class ConnectFailure implements Exception {
  const ConnectFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A one-time code that I show to the person in front of me.
class ConnectCode {
  const ConnectCode({required this.code, required this.expiresAt});

  /// 10 letters/digits, for example 3F9A0C27B1.
  final String code;
  final DateTime expiresAt;

  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);
}

/// Everything the Meet to connect screen needs from "the backend".
abstract class ConnectRepository {
  /// Makes a fresh code. The older code stops working.
  Future<ConnectCode> createCode();

  /// Uses the other person's code. Returns the new chat's id.
  /// Throws [ConnectFailure] if the code is wrong, used or expired.
  Future<String> redeem(String code);
}
