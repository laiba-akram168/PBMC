import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../core/local_notify.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized in background isolates
  await Firebase.initializeApp();
  final n = message.notification;
  if (n != null) {
    await LocalNotify.showInstant(title: n.title ?? 'PBMC', body: n.body ?? '');
  } else if (message.data.isNotEmpty) {
    await LocalNotify.showInstant(
      title: message.data['title'] ?? 'PBMC',
      body: message.data['body'] ?? 'You have an update',
    );
  }
}

class NotificationService {
  static bool _inited = false;

  static Future<void> init() async {
    if (_inited) return;
    _inited = true;

    await Firebase.initializeApp();

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Android 13+ runtime permission. On iOS, this will show system prompt.
    await FirebaseMessaging.instance.requestPermission(
      alert: true, badge: true, sound: true,
      provisional: false,
    );

    // iOS: show alerts when app is foregrounded
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true, badge: true, sound: true,
    );

    // Foreground message handler
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final n = message.notification;
      if (n != null) {
        await LocalNotify.showInstant(title: n.title ?? 'PBMC', body: n.body ?? '');
      } else if (message.data.isNotEmpty) {
        await LocalNotify.showInstant(
          title: message.data['title'] ?? 'PBMC',
          body: message.data['body'] ?? 'You have an update',
        );
      }
    });
  }

  static Future<String?> getToken() => FirebaseMessaging.instance.getToken();
}