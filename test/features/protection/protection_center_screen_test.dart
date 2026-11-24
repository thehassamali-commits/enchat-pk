import 'package:enchat_pk/features/protection/protection_center_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(ProtectionSettings settings) {
  return ChangeNotifierProvider<ProtectionSettings>.value(
    value: settings,
    child: const MaterialApp(home: ProtectionCenterScreen()),
  );
}

void main() {
  testWidgets('shows the title and the first switch is On', (tester) async {
    final settings = ProtectionSettings();
    await tester.pumpWidget(_app(settings));

    expect(find.text('Protection'), findsOneWidget);
    expect(find.text('Meet to connect only'), findsOneWidget);
    expect(settings.isOn(ProtectionSwitch.meetToConnectOnly), isTrue);
  });

  testWidgets('tapping the first switch turns it Off', (tester) async {
    final settings = ProtectionSettings();
    await tester.pumpWidget(_app(settings));

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    expect(settings.isOn(ProtectionSwitch.meetToConnectOnly), isFalse);
  });

  testWidgets('choosing Maximum turns every switch on', (tester) async {
    final settings = ProtectionSettings();
    await tester.pumpWidget(_app(settings));

    await tester.tap(find.text('Maximum'));
    await tester.pump();

    expect(settings.currentPreset, ProtectionPreset.maximum);
  });
}
