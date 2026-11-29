import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/auth/auth_repository.dart';
import 'core/auth/mock_auth_repository.dart';
import 'core/auth/supabase_auth_repository.dart';
import 'core/chat/chat_repository.dart';
import 'core/chat/mock_chat_repository.dart';
import 'core/chat/supabase_chat_repository.dart';
import 'core/config.dart';
import 'core/connect/connect_repository.dart';
import 'core/connect/mock_connect_repository.dart';
import 'core/connect/supabase_connect_repository.dart';
import 'core/storage/key_value_store.dart';
import 'core/storage/shared_prefs_store.dart';
import 'core/verified_contacts.dart';
import 'features/protection/protection_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Small settings kept on the phone (switch positions, verified friends).
  final store = await SharedPrefsKeyValueStore.open();
  final settings = ProtectionSettings(store: store);
  await settings.load();
  final verified = VerifiedContacts(store);
  await verified.load();

  final AuthRepository authRepository;
  final ChatRepository chatRepository;
  final ConnectRepository connectRepository;
  if (AppConfig.useSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    final client = Supabase.instance.client;
    authRepository = SupabaseAuthRepository(client);
    chatRepository = SupabaseChatRepository(client, verified: verified);
    connectRepository = SupabaseConnectRepository(client);
  } else {
    authRepository = MockAuthRepository();
    chatRepository = MockChatRepository();
    connectRepository = MockConnectRepository();
  }

  runApp(
    EnchatApp(
      authRepository: authRepository,
      chatRepository: chatRepository,
      connectRepository: connectRepository,
      protectionSettings: settings,
      verifiedContacts: verified,
    ),
  );
}

/// Root widget of enchat.pk. Owner: Hassam.
///
/// Every part is optional so tests can run the app with demo parts.
class EnchatApp extends StatelessWidget {
  EnchatApp({
    super.key,
    required this.authRepository,
    ChatRepository? chatRepository,
    ConnectRepository? connectRepository,
    ProtectionSettings? protectionSettings,
    VerifiedContacts? verifiedContacts,
  })  : chatRepository = chatRepository ?? MockChatRepository(),
        connectRepository = connectRepository ?? MockConnectRepository(),
        protectionSettings = protectionSettings ?? ProtectionSettings(),
        verifiedContacts =
            verifiedContacts ?? VerifiedContacts(MemoryKeyValueStore());

  final AuthRepository authRepository;
  final ChatRepository chatRepository;
  final ConnectRepository connectRepository;
  final ProtectionSettings protectionSettings;
  final VerifiedContacts verifiedContacts;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ChatRepository>.value(value: chatRepository),
        Provider<ConnectRepository>.value(value: connectRepository),
        ChangeNotifierProvider<ProtectionSettings>.value(
          value: protectionSettings,
        ),
        ChangeNotifierProvider<VerifiedContacts>.value(
          value: verifiedContacts,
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
