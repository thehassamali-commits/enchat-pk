import 'dart:typed_data';

import 'account_repository.dart';

/// Demo account: nothing is stored anywhere.
class MockAccountRepository implements AccountRepository {
  MockAccountRepository({this.delay = const Duration(milliseconds: 200)});

  final Duration delay;
  bool hasAvatar = false;
  bool deleted = false;

  @override
  Future<String?> avatarUrl() async => null;

  @override
  Future<String?> uploadAvatar(Uint8List bytes) async {
    await Future<void>.delayed(delay);
    hasAvatar = true;
    return null;
  }

  @override
  Future<void> removeAvatar() async {
    await Future<void>.delayed(delay);
    hasAvatar = false;
  }

  @override
  Future<void> deleteAccount() async {
    await Future<void>.delayed(delay);
    deleted = true;
  }
}
