import 'package:enchat_pk/core/notifications/push_service.dart';
import 'package:enchat_pk/features/profile/profile_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakePush extends PushService {
  _FakePush({this.isAvailable = true});

  final bool isAvailable;
  bool on = true;
  int forgot = 0;

  @override
  bool get available => isAvailable;

  @override
  bool get enabled => on;

  @override
  Future<void> setEnabled(bool value) async {
    on = value;
    notifyListeners();
  }

  @override
  Future<void> signedIn() async {}

  @override
  Future<void> forget() async => forgot++;
}

Widget _app(_FakePush push) {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const ProfileScreen())],
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<PushService>.value(value: push),
      ChangeNotifierProvider<ProtectionSettings>.value(
        value: ProtectionSettings(startOff: true),
      ),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('the Notifications switch turns notifications on and off',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final push = _FakePush();

    await tester.pumpWidget(_app(push));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('notifications-switch')));
    await tester.pumpAndSettle();
    expect(push.on, isFalse);

    await tester.tap(find.byKey(const ValueKey('notifications-switch')));
    await tester.pumpAndSettle();
    expect(push.on, isTrue);
  });

  testWidgets('without Firebase set up there is no Notifications switch',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_FakePush(isAvailable: false)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('notifications-switch')), findsNothing);
  });
}
