import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../storage/key_value_store.dart';
import 'push_service.dart';

/// Real notifications with Firebase Cloud Messaging.
///
/// The phone gets a token from Firebase and gives it to our database
/// (`register_device_token`, migration 010). When a message or a friend
/// request arrives, a small Supabase function (supabase/functions/push) sends
/// a generic notification to that token. Android shows it by itself when the
/// app is closed or in the background.
class FirebasePushService extends PushService {
  FirebasePushService({
    required this._client,
    required this._store,
    required this._onOpen,
  });

  static const String _prefKey = 'push_enabled';

  final SupabaseClient _client;
  final KeyValueStore _store;
  final void Function(String route) _onOpen;

  bool _available = false;
  bool _enabled = true;
  String? _token;
  StreamSubscription<String>? _refresh;

  @override
  bool get available => _available;

  @override
  bool get enabled => _enabled;

  /// Starts Firebase. Does nothing (and never crashes) when the Firebase
  /// settings are missing from env.json.
  Future<void> init() async {
    if (!AppConfig.firebaseConfigured) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: AppConfig.firebaseApiKey,
          appId: AppConfig.firebaseAppId,
          messagingSenderId: AppConfig.firebaseSenderId,
          projectId: AppConfig.firebaseProjectId,
        ),
      );
      _enabled = (await _store.read(_prefKey)) != '0';
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      final first = await FirebaseMessaging.instance.getInitialMessage();
      if (first != null) {
        // The app was closed and the person tapped a notification.
        Future<void>.delayed(const Duration(seconds: 1), () => _open(first));
      }
      _available = true;
      notifyListeners();
    } catch (_) {
      _available = false;
    }
  }

  void _open(RemoteMessage message) => _onOpen(pushRouteFor(message.data));

  @override
  Future<void> signedIn() async {
    if (!_available || !_enabled) return;
    try {
      // Android 13 and newer asks the person once (a system question).
      await FirebaseMessaging.instance.requestPermission();
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _register(token);
      // ignore: deprecated_member_use
      _refresh ??= FirebaseMessaging.instance.onTokenRefresh.listen(_register);
    } catch (_) {
      // No notifications this time; the app works without them.
    }
  }

  Future<void> _register(String token) async {
    if (_client.auth.currentUser == null) return;
    try {
      await _client.rpc('register_device_token', params: {'p_token': token});
      _token = token;
    } catch (_) {
      // Tried again at the next start.
    }
  }

  @override
  Future<void> setEnabled(bool on) async {
    if (_enabled == on) return;
    _enabled = on;
    notifyListeners();
    try {
      await _store.write(_prefKey, on ? '1' : '0');
    } catch (_) {}
    if (on) {
      await signedIn();
    } else {
      await forget();
    }
  }

  @override
  Future<void> forget() async {
    if (!_available) return;
    final token = _token;
    try {
      if (token != null && _client.auth.currentUser != null) {
        await _client.rpc('remove_device_token', params: {'p_token': token});
      }
    } catch (_) {}
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
    _token = null;
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }
}
