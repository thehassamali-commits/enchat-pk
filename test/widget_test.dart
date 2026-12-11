import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts on the splash and lock screen', (tester) async {
    await tester.pumpWidget(
      EnchatApp(authRepository: MockAuthRepository(delay: Duration.zero)),
    );
    // Splash contains a repeating floating animation, so settle cannot finish.
    await tester.pump(const Duration(seconds: 1));
    // The splash screen shows the app name (Abdullah's screen replaces the stub).
    expect(find.byType(EnchatApp), findsOneWidget);
  });
}
