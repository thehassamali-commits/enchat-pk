import 'package:enchat_pk/app/glass.dart';
import 'package:enchat_pk/app/motion.dart';
import 'package:enchat_pk/app/theme.dart';
import 'package:enchat_pk/shared/widgets/app_buttons.dart';
import 'package:enchat_pk/shared/widgets/sign_in_overlay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget home, {AppPalette palette = AppPalette.light}) =>
    MaterialApp(theme: buildTheme(palette), home: home);

void main() {
  testWidgets('a glass screen draws the backdrop once, also when nested', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const GlassScaffold(body: GlassScaffold(body: Text('inside')))),
    );
    expect(find.text('inside'), findsOneWidget);
    expect(find.byType(AuroraBackground), findsOneWidget);
  });

  testWidgets('light and dark both build the glass pieces', (tester) async {
    for (final palette in [AppPalette.light, AppPalette.dark]) {
      await tester.pumpWidget(
        _app(
          GlassScaffold(
            body: Column(
              children: [
                const GlassCard(child: Text('card')),
                GlassPanel(child: const Text('panel')),
                PrimaryButton(label: 'Go', onPressed: () {}),
                SecondaryButton(label: 'Other', onPressed: () {}),
              ],
            ),
          ),
          palette: palette,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('card'), findsOneWidget);
      expect(find.text('panel'), findsOneWidget);
      expect(find.text('Go'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);
    }
  });

  testWidgets('a screen with its own colour skips the backdrop', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const GlassScaffold(backgroundColor: Colors.black, body: Text('x'))),
    );
    expect(find.byType(AuroraBackground), findsNothing);
  });

  testWidgets('the primary button taps, and is off while loading', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Column(
            children: [
              PrimaryButton(label: 'Go', onPressed: () => taps++),
              PrimaryButton(
                label: 'Busy',
                onPressed: () => taps += 10,
                loading: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    // The loading button owns an indeterminate spinner, so the tree never
    // fully settles while it is mounted.
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
    // While loading the label is replaced by a spinner and taps do nothing.
    expect(find.text('Busy'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Pressable shrinks to 0.97 while pressed', (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Center(child: Pressable(child: Text('tap'))),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('tap')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.97,
    );
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
  });

  testWidgets('the sign in overlay shows its words and then Welcome', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Scaffold(body: SignInOverlay())));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Signing you in...'), findsOneWidget);

    await tester.pumpWidget(
      _app(const Scaffold(body: SignInOverlay(success: true))),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Welcome!'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('items after the first few appear at once', (tester) async {
    await tester.pumpWidget(
      _app(const Scaffold(body: FadeSlideIn(index: 9, child: Text('late')))),
    );
    expect(find.text('late'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FadeSlideIn),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
  });

  testWidgets('shake and count up build without trouble', (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Column(
            children: [
              Shake(trigger: 0, child: Text('s')),
              CountUp(value: 7),
              Floating(child: Text('f')),
              Pulse(child: Text('p')),
            ],
          ),
        ),
      ),
    );
    // Floating and Pulse repeat forever; advance through the one-shot count-up.
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('7'), findsOneWidget);
    expect(find.text('s'), findsOneWidget);
  });
}
