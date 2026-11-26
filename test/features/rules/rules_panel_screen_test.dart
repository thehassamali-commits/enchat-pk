import 'package:enchat_pk/core/models/message_rules.dart';
import 'package:enchat_pk/features/rules/rules_panel_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A taller test screen, so every button is visible and can be tapped.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Pretends to be the chat screen: opens the Rules panel and shows what comes back.
class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  MessageRules? _result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            onPressed: () async {
              final rules = await context.push<MessageRules>(
                '/rules',
                extra: const MessageRules(openLimit: 3),
              );
              setState(() => _result = rules);
            },
            child: const Text('open rules'),
          ),
          Text('result: ${_result?.labels.join('|') ?? 'none'}'),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('the summary follows the choices', (tester) async {
    _tall(tester);
    await tester.pumpWidget(const MaterialApp(home: RulesPanelScreen()));
    expect(find.textContaining('normal message'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('open-limit-2')));
    await tester.pump();
    expect(find.textContaining('only 2 times'), findsOneWidget);

    await tester.tap(find.text('Disappear after reading'));
    await tester.pump();
    expect(find.textContaining('disappears after it is read'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sealed-1h')));
    await tester.pump();
    expect(find.textContaining('Sealed until'), findsWidgets);
  });

  testWidgets('Reset all brings back a normal message', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: RulesPanelScreen(initial: MessageRules(openLimit: 5)),
      ),
    );
    expect(find.textContaining('only 5 times'), findsOneWidget);

    await tester.tap(find.text('Reset all'));
    await tester.pump();
    expect(find.textContaining('normal message'), findsOneWidget);
  });

  testWidgets('Apply sends the rules back to the chat', (tester) async {
    _tall(tester);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const _Host()),
        GoRoute(
          path: '/rules',
          builder: (context, state) => const RulesPanelScreen(),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('result: none'), findsOneWidget);

    await tester.tap(find.text('open rules'));
    await tester.pumpAndSettle();
    // The chat passed an open limit of 3, so the panel starts there.
    expect(find.textContaining('only 3 times'), findsOneWidget);

    await tester.tap(find.text('Disappear after reading'));
    await tester.pump();
    await tester.tap(find.text('Apply to next message'));
    await tester.pumpAndSettle();

    expect(
      find.text('result: Opens 3 times|Disappears after reading'),
      findsOneWidget,
    );
  });
}
