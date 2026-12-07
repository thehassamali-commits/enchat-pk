import 'package:enchat_pk/app/app_prefs.dart';
import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/features/profile/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Settings lets the person pick Dark', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = AppPrefs();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(
            value: MockAuthRepository(delay: Duration.zero),
          ),
          ChangeNotifierProvider<AppPrefs>.value(value: prefs),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.themeMode, AppThemeMode.dark);
  });
}
