import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart' show Color;

class LocalNotify {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    // Android initialization with background notification support
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization with background notification support
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle notification tap here
        print('Notification tapped: ${response.payload}');
      },
      onDidReceiveBackgroundNotificationResponse:
          _onBackgroundNotificationTapped,
    );

    // Android notification channel with high priority
    // This ensures notifications show even when app is closed
    const channel = AndroidNotificationChannel(
      'pbmc_general',
      'PBMC General',
      importance: Importance.max,
      description: 'General PBMC notifications',
      playSound: true,
      enableVibration: true,
      showBadge: true,
      enableLights: true,
      ledColor: Color(0xFF5E3A6E),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    // Request exact alarm permission for Android 12+ (for scheduled notifications)
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.requestExactAlarmsPermission();
    }
  }

  /// Handle notification tap when app is in background/terminated
  @pragma('vm:entry-point')
  static void _onBackgroundNotificationTapped(NotificationResponse response) {
    print('Background notification tapped: ${response.payload}');
    // This runs even when app is closed
  }

  static Future<void> showInstant({
    required String title,
    required String body,
  }) async {
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'pbmc_general',
          'PBMC General',
          channelDescription: 'General PBMC notifications',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          showWhen: true,
          visibility: NotificationVisibility.public,
          // These settings ensure notification shows when app is closed
          autoCancel: true,
          ongoing: false,
          styleInformation: BigTextStyleInformation(''),
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          badgeNumber: 1,
        ),
      ),
    );
  }

  static Future<void> requestPermission() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  static Future<void> testNotification() async {
    await showInstant(
      title: 'Test Notification',
      body: 'This is a test notification from PBMC.',
    );
  }

  // ========== APPOINTMENT NOTIFICATIONS ==========

  /// Show appointment booking confirmation
  static Future<void> showAppointmentBooked({
    required String doctorName,
    required String appointmentDate,
    required String appointmentTime,
  }) async {
    await showInstant(
      title: '✅ Appointment Confirmed',
      body:
          'Your appointment with Dr. $doctorName is scheduled for $appointmentDate at $appointmentTime',
    );
  }

  /// Show appointment rescheduled notification
  static Future<void> showAppointmentRescheduled({
    required String doctorName,
    required String newDate,
    required String newTime,
  }) async {
    await showInstant(
      title: '🔄 Appointment Rescheduled',
      body:
          'Your appointment with Dr. $doctorName has been moved to $newDate at $newTime',
    );
  }

  /// Show appointment cancelled notification
  static Future<void> showAppointmentCancelled({
    required String doctorName,
  }) async {
    await showInstant(
      title: '❌ Appointment Cancelled',
      body: 'Your appointment with Dr. $doctorName has been cancelled',
    );
  }

  /// Show appointment reminder (for scheduled notifications)
  static Future<void> showAppointmentReminder({
    required String doctorName,
    required String method,
    required int minutesBefore,
  }) async {
    await showInstant(
      title: '⏰ Appointment Reminder',
      body:
          'Your $method session with Dr. $doctorName starts in $minutesBefore minutes!',
    );
  }

  // ========== PAYMENT NOTIFICATIONS ==========

  /// Show payment success notification
  static Future<void> showPaymentSuccess({
    required String doctorName,
    required double amount,
  }) async {
    await showInstant(
      title: '💳 Payment Successful',
      body:
          'Payment of Rs. ${amount.toStringAsFixed(0)} for Dr. $doctorName confirmed',
    );
  }

  /// Show payment failed notification
  static Future<void> showPaymentFailed() async {
    await showInstant(
      title: '❌ Payment Failed',
      body: 'Your payment could not be processed. Please try again.',
    );
  }

  // ========== CHAT NOTIFICATIONS ==========

  /// Show new message notification
  static Future<void> showNewMessage({
    required String senderName,
    required String message,
  }) async {
    await showInstant(
      title: '💬 New message from $senderName',
      body: message.length > 50 ? '${message.substring(0, 50)}...' : message,
    );
  }

  // ========== MARKETPLACE NOTIFICATIONS ==========

  /// Show order placed notification
  static Future<void> showOrderPlaced({
    required String orderId,
    required double amount,
  }) async {
    await showInstant(
      title: '🛒 Order Placed Successfully',
      body:
          'Your order #$orderId for Rs. ${amount.toStringAsFixed(0)} is confirmed',
    );
  }

  /// Show order shipped notification
  static Future<void> showOrderShipped({required String orderId}) async {
    await showInstant(
      title: '📦 Order Shipped',
      body: 'Your order #$orderId is on its way!',
    );
  }

  /// Show order delivered notification
  static Future<void> showOrderDelivered({required String orderId}) async {
    await showInstant(
      title: '✅ Order Delivered',
      body: 'Your order #$orderId has been delivered!',
    );
  }

  // ========== DOCTOR NOTIFICATIONS ==========

  /// Show new appointment request for doctor
  static Future<void> showNewAppointmentRequest({
    required String motherName,
    required String requestedTime,
  }) async {
    await showInstant(
      title: '👤 New Appointment Request',
      body: '$motherName requested an appointment for $requestedTime',
    );
  }

  /// Show payment received for doctor
  static Future<void> showPaymentReceived({
    required String motherName,
    required double amount,
  }) async {
    await showInstant(
      title: '💰 Payment Received',
      body:
          'Payment of Rs. ${amount.toStringAsFixed(0)} received from $motherName',
    );
  }

  // ========== TESTING & DEBUG ==========

  /// Test background notification
  /// Close the app and call this method to verify notifications work when app is closed
  static Future<void> testBackgroundNotification() async {
    await showInstant(
      title: '🔔 Background Test',
      body: 'This notification should appear even when the app is closed!',
    );
    print(
      '✅ Background notification test sent - Close the app to verify it shows',
    );
  }
}
