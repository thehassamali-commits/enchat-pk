import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_prefs.dart';
import 'app/router.dart';
import 'app/theme_host.dart';
import 'core/account/account_repository.dart';
import 'core/account/image_picker_photo_picker.dart';
import 'core/account/mock_account_repository.dart';
import 'core/account/supabase_account_repository.dart';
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
import 'core/lock/app_lock_service.dart';
import 'core/notifications/firebase_push_service.dart';
import 'core/notifications/push_service.dart';
import 'core/lock/panic_wiper.dart';
import 'core/lock/screen_guard.dart';
import 'core/media/device_media.dart';
import 'core/media/device_media_impl.dart';
import 'core/media/media_store.dart';
import 'core/media/mock_media_store.dart';
import 'core/media/supabase_media_store.dart';
import 'core/lock/unlock_log.dart';
import 'core/social/mock_social_repository.dart';
import 'core/social/social_repository.dart';
import 'core/social/supabase_social_repository.dart';
import 'core/storage/key_value_store.dart';
import 'core/storage/shared_prefs_store.dart';
import 'core/verified_contacts.dart';
import 'features/auth/lock_gate.dart';
import 'features/protection/protection_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Small settings kept on the phone (switch positions, verified friends).
  final store = await SharedPrefsKeyValueStore.open();
  // Every protection starts Off; people turn on what they want (or follow the
  // first-run guide).
  final settings = ProtectionSettings(store: store, startOff: true);
  await settings.load();
  final prefs = AppPrefs(store: store);
  await prefs.load();
  final verified = VerifiedContacts(store);
  await verified.load();

  // Secrets (private key seed, PIN hashes) live in the phone's secure storage.
  final secrets = SecureKeyStore();

  // The "Block screenshots" switch turns the Android secure window on or off.
  ScreenBlocker(settings: settings, guard: ChannelScreenGuard());

  // App lock, panic PIN and the unlock attempt log.
  final unlockLog = UnlockLog(store);
  await unlockLog.load();
  late final PanicWiper wiper;
  final appLock = AppLockService(
    secrets: secrets,
    log: unlockLog,
    shouldLog: () => settings.isOn(ProtectionSwitch.unlockLog),
    onPanic: () => wiper.wipe(),
  );
  await appLock.load();

  final AuthRepository authRepository;
  final ChatRepository chatRepository;
  final ConnectRepository connectRepository;
  final SocialRepository socialRepository;
  final AccountRepository accountRepository;
  final MediaStore mediaStore;
  E2eeService? e2ee;
  PushService? push;
  if (AppConfig.useSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    final client = Supabase.instance.client;
    mediaStore = SupabaseMediaStore(
      client,
      currentUserId: () => client.auth.currentUser?.id,
    );

    // End-to-end encryption. The private key stays in the phone's secure
    // storage; only the public key goes to the server.
    final crypto = MessageCrypto();
    final service = E2eeService(
      identity: IdentityService(
        store: secrets,
        crypto: crypto,
        currentUserId: () => client.auth.currentUser?.id,
      ),
      directory: SupabasePublicKeyDirectory(client),
      pins: store,
      currentUserId: () => client.auth.currentUser?.id,
      crypto: crypto,
    );
    e2ee = service;

    // Notifications (optional: needs the Firebase values in env.json).
    final firebasePush = FirebasePushService(
      client: client,
      store: store,
      onOpen: (route) => appRouter.go(route),
    );
    await firebasePush.init();
    push = firebasePush;

    wiper = PanicWiper(
      forgetPush: firebasePush.forget,
      secrets: secrets,
      store: store,
      signOut: () => client.auth.signOut(scope: SignOutScope.global),
      clearVerified: verified.clearAll,
      forgetKeys: () {
        service.forgetEverything();
        mediaStore.clearCache();
      },
    );

    // Publish my public key whenever someone is signed in (also at startup).
    Future<void> publishKey() async {
      try {
        await service.ensureKeyPublished();
      } catch (_) {
        // Try again next time; sending will explain if it is still missing.
      }
    }

    if (client.auth.currentSession != null) {
      unawaited(publishKey());
      unawaited(firebasePush.signedIn());
    }
    client.auth.onAuthStateChange.listen((state) {
      if (state.session == null) mediaStore.clearCache();
      if (state.session != null) {
        unawaited(publishKey());
        unawaited(firebasePush.signedIn());
      }
    });

    authRepository = SupabaseAuthRepository(
      client,
      googleWebClientId: AppConfig.googleWebClientId,
    );
    chatRepository = SupabaseChatRepository(
      client,
      e2ee: service,
      verified: verified,
    );
    connectRepository = SupabaseConnectRepository(client);
    socialRepository = SupabaseSocialRepository(client);
    accountRepository = SupabaseAccountRepository(client);
  } else {
    authRepository = MockAuthRepository();
    mediaStore = MockMediaStore();
    final demoChats = MockChatRepository();
    chatRepository = demoChats;
    connectRepository = MockConnectRepository();
    socialRepository =
        MockSocialRepository(onFriendAdded: demoChats.addConversation);
    accountRepository = MockAccountRepository();
    wiper = PanicWiper(
      secrets: secrets,
      store: store,
      signOut: authRepository.logOut,
      clearVerified: verified.clearAll,
    );
  }

  runApp(
    EnchatApp(
      authRepository: authRepository,
      chatRepository: chatRepository,
      connectRepository: connectRepository,
      socialRepository: socialRepository,
      accountRepository: accountRepository,
      photoPicker: ImagePickerPhotoPicker(),
      mediaStore: mediaStore,
      imagePicker: ImagePickerSource(),
      voiceRecorder: RecordVoiceRecorder(),
      voicePlayer: AudioplayersVoicePlayer(),
      pushService: push,
      protectionSettings: settings,
      prefs: prefs,
      verifiedContacts: verified,
      e2ee: e2ee,
      appLock: appLock,
      unlockLog: unlockLog,
      panicWiper: wiper,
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
    this.socialRepository,
    this.accountRepository,
    this.photoPicker,
    this.mediaStore,
    this.imagePicker,
    this.voiceRecorder,
    this.voicePlayer,
    this.pushService,
    ProtectionSettings? protectionSettings,
    AppPrefs? prefs,
    VerifiedContacts? verifiedContacts,
    this.e2ee,
    this.appLock,
    this.unlockLog,
    this.panicWiper,
  })  : chatRepository = chatRepository ?? MockChatRepository(),
        connectRepository = connectRepository ?? MockConnectRepository(),
        protectionSettings = protectionSettings ?? ProtectionSettings(),
        prefs = prefs ?? AppPrefs(tourSeen: true),
        verifiedContacts =
            verifiedContacts ?? VerifiedContacts(MemoryKeyValueStore());

  final AuthRepository authRepository;
  final ChatRepository chatRepository;
  final ConnectRepository connectRepository;

  /// Finding people, friend requests, profile picture. Null in tests that do
  /// not need them: those screens then hide the related buttons.
  final SocialRepository? socialRepository;
  final AccountRepository? accountRepository;
  final PhotoPicker? photoPicker;

  /// Pictures and voice notes in chats. Null in tests that do not need them:
  /// the chat then has no "+" and no microphone button.
  final MediaStore? mediaStore;
  final ImageSourcePicker? imagePicker;
  final VoiceRecorder? voiceRecorder;
  final VoicePlayer? voicePlayer;

  /// Phone notifications. Null in demo mode and tests.
  final PushService? pushService;
  final ProtectionSettings protectionSettings;
  final AppPrefs prefs;
  final VerifiedContacts verifiedContacts;

  /// Null in demo mode (no encryption there).
  final E2eeService? e2ee;

  /// App lock, unlock log and panic wipe. Null in demo parts and tests: then
  /// there is no lock.
  final AppLockService? appLock;
  final UnlockLog? unlockLog;
  final PanicWiper? panicWiper;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ChatRepository>.value(value: chatRepository),
        Provider<ConnectRepository>.value(value: connectRepository),
        if (socialRepository != null)
          Provider<SocialRepository>.value(value: socialRepository!),
        if (accountRepository != null)
          Provider<AccountRepository>.value(value: accountRepository!),
        if (photoPicker != null)
          Provider<PhotoPicker>.value(value: photoPicker!),
        if (mediaStore != null)
          Provider<MediaStore?>.value(value: mediaStore),
        if (imagePicker != null)
          Provider<ImageSourcePicker?>.value(value: imagePicker),
        if (voiceRecorder != null)
          Provider<VoiceRecorder?>.value(value: voiceRecorder),
        if (voicePlayer != null)
          ListenableProvider<VoicePlayer?>.value(value: voicePlayer),
        if (pushService != null)
          ChangeNotifierProvider<PushService>.value(value: pushService!),
        Provider<E2eeService?>.value(value: e2ee),
        Provider<SafetyKeys?>.value(value: e2ee),
        ChangeNotifierProvider<AppLockService?>.value(value: appLock),
        ChangeNotifierProvider<UnlockLog?>.value(value: unlockLog),
        Provider<PanicWiper?>.value(value: panicWiper),
        ChangeNotifierProvider<ProtectionSettings>.value(
          value: protectionSettings,
        ),
        ChangeNotifierProvider<AppPrefs>.value(value: prefs),
        ChangeNotifierProvider<VerifiedContacts>.value(
          value: verifiedContacts,
        ),
      ],
      child: ThemeHost(
        prefs: prefs,
        builder: (context, theme) => MaterialApp.router(
          title: 'Enchat',
          debugShowCheckedModeBanner: false,
          theme: theme,
          routerConfig: appRouter,
          builder: (context, child) => LockGate(
            lock: appLock,
            settings: protectionSettings,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
