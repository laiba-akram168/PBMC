import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotify {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _inited = false;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'therapy_channel',
    'Therapy Notifications',
    description: 'Reminders and session updates',
    importance: Importance.max,
  );

  static Future<void> init() async {
    if (_inited) return;
    _inited = true;

    const initAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initIOS = DarwinInitializationSettings();

    await _plugin.initialize(const InitializationSettings(
      android: initAndroid,
      iOS: initIOS,
    ));

    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);
  }

  static Future<void> showInstant({required String title, required String body}) async {
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'therapy_channel',
          'Therapy Notifications',
          channelDescription: 'Reminders and session updates',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }
}