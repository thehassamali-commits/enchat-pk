import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/app_lock_service.dart';
import 'package:enchat_pk/features/protection/pin_setup_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

AppLockService _newLock() =>
    AppLockService(secrets: MemoryKeyStore(), iterations: 1);

/// Opens the screen from a button so we can read what it returns.
class _Host extends StatefulWidget {
  const _Host(this.mode);

  final PinSetupMode mode;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool? result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            key: const ValueKey('open'),
            onPressed: () async {
              final r = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => PinSetupScreen(mode: widget.mode),
                ),
              );
              setState(() => result = r);
            },
            child: const Text('open'),
          ),
          Text('result: $result', key: const ValueKey('result')),
        ],
      ),
    );
  }
}

Future<void> _open(
  WidgetTester tester,
  AppLockService lock,
  PinSetupMode mode,
) async {
  tester.view.physicalSize = const Size(800, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<AppLockService?>.value(
      value: lock,
      child: MaterialApp(home: _Host(mode)),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('open')));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.byKey(ValueKey('pin-key-$d')));
    await tester.pump();
  }
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

String _title(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('pin-setup-title'))).data!;

void main() {
  testWidgets('create: PIN twice, skip the panic PIN, saved', (tester) async {
    final lock = _newLock();
    await _open(tester, lock, PinSetupMode.create);
    expect(_title(tester), 'Choose a 4 digit PIN');

    await _type(tester, '2580');
    expect(_title(tester), 'Enter the PIN again');
    await _type(tester, '2580');
    expect(_title(tester), 'Panic PIN (optional)');

    await tester.tap(find.byKey(const ValueKey('skip-panic')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(lock.isConfigured, isTrue);
    expect(find.text('result: true'), findsOneWidget);
    expect((await tester.runAsync(() => lock.unlock('2580')))!.unlocked, isTrue);
  });

  testWidgets('different PINs start again', (tester) async {
    final lock = _newLock();
    await _open(tester, lock, PinSetupMode.create);
    await _type(tester, '2580');
    await _type(tester, '2581');
    expect(_title(tester), 'Choose a 4 digit PIN');
    expect(find.textContaining('different'), findsOneWidget);
    expect(lock.isConfigured, isFalse);
  });

  testWidgets('a panic PIN must differ from the PIN, then it works',
      (tester) async {
    var wiped = 0;
    final lock = AppLockService(
      secrets: MemoryKeyStore(),
      iterations: 1,
      onPanic: () async => wiped++,
    );
    await _open(tester, lock, PinSetupMode.create);
    await _type(tester, '2580');
    await _type(tester, '2580');
    await tester.tap(find.byKey(const ValueKey('add-panic')));
    await tester.pumpAndSettle();
    expect(_title(tester), 'Choose your panic PIN');

    await _type(tester, '2580');
    expect(find.textContaining('must be different'), findsOneWidget);

    await _type(tester, '9753');
    await _type(tester, '9753');
    expect(lock.isConfigured, isTrue);
    expect(
      (await tester.runAsync(() => lock.unlock('9753')))!.outcome,
      UnlockOutcome.panic,
    );
    expect(wiped, 1);
  });

  testWidgets('verify mode: right PIN returns true, close returns false',
      (tester) async {
    final lock = _newLock();
    await tester.runAsync(() => lock.configure(pin: '1111'));
    await _open(tester, lock, PinSetupMode.verify);
    expect(_title(tester), 'Enter your current PIN');

    await _type(tester, '2222');
    expect(find.textContaining('Wrong PIN'), findsOneWidget);

    await _type(tester, '1111');
    expect(find.text('result: true'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pin-setup-close')));
    await tester.pumpAndSettle();
    expect(find.text('result: false'), findsOneWidget);
  });

  testWidgets('change mode asks the old PIN, then sets a new one',
      (tester) async {
    final lock = _newLock();
    await tester.runAsync(() => lock.configure(pin: '1111'));
    await _open(tester, lock, PinSetupMode.change);
    await _type(tester, '1111');
    expect(_title(tester), 'Choose a 4 digit PIN');
    await _type(tester, '3333');
    await _type(tester, '3333');
    await tester.tap(find.byKey(const ValueKey('skip-panic')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect((await tester.runAsync(() => lock.unlock('3333')))!.unlocked, isTrue);
    expect((await tester.runAsync(() => lock.unlock('1111')))!.unlocked, isFalse);
  });

  testWidgets('without an app lock the screen says so', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PinSetupScreen()),
    );
    expect(find.textContaining('not available'), findsOneWidget);
  });
}
