import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/auth/auth_repository.dart';
import 'core/auth/mock_auth_repository.dart';
import 'core/auth/supabase_auth_repository.dart';
import 'core/config.dart';
import 'features/protection/protection_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AuthRepository authRepository;
  if (AppConfig.useSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    authRepository = SupabaseAuthRepository(Supabase.instance.client);
  } else {
    authRepository = MockAuthRepository();
  }

  runApp(EnchatApp(authRepository: authRepository));
}

/// Root widget of enchat.pk. Owner: Hassam.
class EnchatApp extends StatelessWidget {
  const EnchatApp({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        ChangeNotifierProvider<ProtectionSettings>(
          create: (_) => ProtectionSettings(),
        ),
      ],
      child: MaterialApp.router(
        title: 'enchat.pk',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: appRouter,
      ),
    );
  }
}
