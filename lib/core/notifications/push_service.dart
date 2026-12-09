import 'package:flutter/foundation.dart';

/// Phone notifications (new message, friend request). The text of a message
/// is never put in a notification: the server cannot read messages (they are
/// end-to-end encrypted), so it only says "New message".
///
/// Screens only know this interface. The real one uses Firebase Cloud
/// Messaging; without Firebase settings [available] is false and the app
/// simply has no notifications.
abstract class PushService extends ChangeNotifier {
  /// Firebase is set up and running.
  bool get available;

  /// The person's "Notifications" switch.
  bool get enabled;

  /// Turns the switch. On: registers this phone. Off: forgets it.
  Future<void> setEnabled(bool on);

  /// Call when someone is signed in (also at app start).
  Future<void> signedIn();

  /// Call BEFORE logging out, wiping or deleting the account, so this phone
  /// stops receiving notifications for that account.
  Future<void> forget();
}

/// Where a tapped notification should take the person.
/// [data] is the small data part the server sends with the notification.
String pushRouteFor(Map<String, dynamic> data) {
  switch (data['type']) {
    case 'request':
      return '/requests';
    default:
      return '/chats';
  }
}
