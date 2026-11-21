import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repo = MockAuthRepository(delay: Duration.zero);

  test('a taken handle is not available, a new one is', () async {
    expect(await repo.handleAvailable('Hassam'), isFalse);
    expect(await repo.handleAvailable('brand_new_user'), isTrue);
  });

  test('wrong password throws an AuthFailure', () async {
    expect(
      () => repo.logIn(email: 'a@b.co', password: 'wrongpassword1'),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('log in then log out changes isSignedIn', () async {
    await repo.logIn(email: 'a@b.co', password: 'rightpassword1');
    expect(repo.isSignedIn, isTrue);
    await repo.logOut();
    expect(repo.isSignedIn, isFalse);
  });
}
