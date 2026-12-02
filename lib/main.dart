import 'dart:async';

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
import 'core/crypto/e2ee_service.dart';
import 'core/crypto/identity_service.dart';
import 'core/crypto/message_crypto.dart';
import 'core/crypto/secure_key_store.dart';
import 'core/crypto/supabase_public_key_directory.dart';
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
  E2eeService? e2ee;
  if (AppConfig.useSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    final client = Supabase.instance.client;

    // End-to-end encryption. The private key stays in the phone's secure
    // storage; only the public key goes to the server.
    final crypto = MessageCrypto();
    final service = E2eeService(
      identity: IdentityService(
        store: SecureKeyStore(),
        crypto: crypto,
        currentUserId: () => client.auth.currentUser?.id,
      ),
      directory: SupabasePublicKeyDirectory(client),
      pins: store,
      currentUserId: () => client.auth.currentUser?.id,
      crypto: crypto,
    );
    e2ee = service;

    // Publish my public key whenever someone is signed in (also at startup).
    Future<void> publishKey() async {
      try {
        await service.ensureKeyPublished();
      } catch (_) {
        // Try again next time; sending will explain if it is still missing.
      }
    }

    if (client.auth.currentSession != null) unawaited(publishKey());
    client.auth.onAuthStateChange.listen((state) {
      if (state.session != null) unawaited(publishKey());
    });

    authRepository = SupabaseAuthRepository(client);
    chatRepository = SupabaseChatRepository(
      client,
      e2ee: service,
      verified: verified,
    );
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
      e2ee: e2ee,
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
    this.e2ee,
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

  /// Null in demo mode (no encryption there).
  final E2eeService? e2ee;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ChatRepository>.value(value: chatRepository),
        Provider<ConnectRepository>.value(value: connectRepository),
        Provider<E2eeService?>.value(value: e2ee),
        Provider<SafetyKeys?>.value(value: e2ee),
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
