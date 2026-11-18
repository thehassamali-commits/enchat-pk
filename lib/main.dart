import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme.dart';

void main() => runApp(const EnchatApp());

/// Root widget of enchat.pk. Owner: Hassam.
class EnchatApp extends StatelessWidget {
  const EnchatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'enchat.pk',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: appRouter,
    );
  }
}
