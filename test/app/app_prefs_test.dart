import 'package:enchat_pk/app/app_prefs.dart';
import 'package:enchat_pk/app/theme.dart';
import 'package:enchat_pk/app/theme_host.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() => AppColors.use(AppPalette.light));

  test('starts on "follow the phone" and the guide not seen', () {
    final prefs = AppPrefs();
    expect(prefs.themeMode, AppThemeMode.system);
    expect(prefs.tourDone, isFalse);
  });

  test('follows the phone, or the choice made', () {
    final prefs = AppPrefs();
    expect(prefs.isDark(Brightness.dark), isTrue);
    expect(prefs.isDark(Brightness.light), isFalse);
  });

  test('the look and the guide are remembered', () async {
    final store = MemoryKeyValueStore();
    final first = AppPrefs(store: store);
    await first.setThemeMode(AppThemeMode.dark);
    await first.markTourDone();

    final second = AppPrefs(store: store);
    await second.load();
    expect(second.themeMode, AppThemeMode.dark);
    expect(second.tourDone, isTrue);
    expect(second.isDark(Brightness.light), isTrue);
  });

  testWidgets('choosing Dark switches the colours of the whole app',
      (tester) async {
    final prefs = AppPrefs();
    await tester.pumpWidget(
      ThemeHost(
        prefs: prefs,
        builder: (context, theme) => MaterialApp(
          theme: theme,
          home: const Scaffold(body: Text('hello')),
        ),
      ),
    );
    expect(AppColors.bg, AppPalette.light.bg);

    await prefs.setThemeMode(AppThemeMode.dark);
    await tester.pumpAndSettle();
    expect(AppColors.bg, AppPalette.dark.bg);
    expect(find.text('hello'), findsOneWidget);

    await prefs.setThemeMode(AppThemeMode.light);
    await tester.pumpAndSettle();
    expect(AppColors.bg, AppPalette.light.bg);
  });
}
