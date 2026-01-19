import 'dart:developer';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Initialize the notification service
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      log('📱 [LOCAL_NOTIF] Initializing notification service...');

      // Initialize timezone database
      tz.initializeTimeZones();

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      await _requestPermissions();

      _initialized = true;
      log('✅ [LOCAL_NOTIF] Notification service initialized successfully');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Initialization error: $e');
    }
  }

  /// Request notification permissions
  static Future<bool> _requestPermissions() async {
    try {
      // Android 13+ permissions
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
      }

      // iOS permissions
      final iosPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosPlugin != null) {
        await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      return true;
    } catch (e) {
      log('⚠️ [LOCAL_NOTIF] Permission request error: $e');
      return false;
    }
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    log('📱 [LOCAL_NOTIF] Notification tapped: ${response.payload}');
    // Handle navigation based on payload
    // You can parse the payload and navigate to specific screens
  }

  /// Show immediate notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      if (!_initialized) await initialize();

      const androidDetails = AndroidNotificationDetails(
        'pbmc_channel',
        'PBMC Notifications',
        channelDescription: 'Notifications for PBMC app',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.show(id, title, body, details, payload: payload);
      log('✅ [LOCAL_NOTIF] Notification shown: $title');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Error showing notification: $e');
    }
  }

  /// Schedule notification for a specific time
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    try {
      if (!_initialized) await initialize();

      const androidDetails = AndroidNotificationDetails(
        'pbmc_scheduled_channel',
        'PBMC Scheduled Notifications',
        channelDescription: 'Scheduled notifications for PBMC app',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledTime, tz.local),
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      log('✅ [LOCAL_NOTIF] Notification scheduled for: $scheduledTime');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Error scheduling notification: $e');
    }
  }

  /// Cancel a specific notification
  static Future<void> cancelNotification(int id) async {
    try {
      await _notifications.cancel(id);
      log('✅ [LOCAL_NOTIF] Notification cancelled: $id');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Error cancelling notification: $e');
    }
  }

  /// Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    try {
      await _notifications.cancelAll();
      log('✅ [LOCAL_NOTIF] All notifications cancelled');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Error cancelling all notifications: $e');
    }
  }

  // ========== HEALTH CHECK-IN REMINDERS ==========

  /// Notification ID for daily health check-in reminder
  static const int healthCheckinReminderId = 9999;

  /// Schedule daily health check-in reminder at a specific time
  static Future<void> scheduleDailyHealthCheckinReminder({
    required int hour,
    required int minute,
  }) async {
    try {
      if (!_initialized) await initialize();

      // Cancel any existing health check-in reminder
      await cancelNotification(healthCheckinReminderId);

      const androidDetails = AndroidNotificationDetails(
        'pbmc_health_checkin_channel',
        'Health Check-in Reminders',
        channelDescription: 'Daily reminders for health check-ins',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Calculate next occurrence of the scheduled time
      final now = DateTime.now();
      var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);

      // If the time has already passed today, schedule for tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      await _notifications.zonedSchedule(
        healthCheckinReminderId,
        'Daily Health Check-in',
        'Time to log your daily health! Track your vitals, mood, and wellness.',
        tz.TZDateTime.from(scheduledDate, tz.local),
        details,
        payload: 'health_checkin_reminder',
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time, // Repeats daily at this time
      );

      log('✅ [LOCAL_NOTIF] Daily health check-in reminder scheduled for $hour:${minute.toString().padLeft(2, '0')}');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Error scheduling health check-in reminder: $e');
    }
  }

  /// Cancel daily health check-in reminder
  static Future<void> cancelDailyHealthCheckinReminder() async {
    try {
      await cancelNotification(healthCheckinReminderId);
      log('✅ [LOCAL_NOTIF] Daily health check-in reminder cancelled');
    } catch (e) {
      log('❌ [LOCAL_NOTIF] Error cancelling health check-in reminder: $e');
    }
  }

  // ========== APPOINTMENT NOTIFICATIONS ==========

  /// Show appointment booking confirmation
  static Future<void> showAppointmentBookedNotification({
    required String doctorName,
    required DateTime appointmentTime,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '✅ Appointment Confirmed',
      body:
          'Your appointment with Dr. $doctorName is scheduled for ${_formatDateTime(appointmentTime)}',
      payload: 'appointment_booked',
    );
  }

  /// Schedule appointment reminder (10 minutes before)
  static Future<void> scheduleAppointmentReminder({
    required int appointmentId,
    required String doctorName,
    required DateTime appointmentTime,
    required String method,
  }) async {
    final reminderTime = appointmentTime.subtract(const Duration(minutes: 10));

    // Only schedule if reminder time is in the future
    if (reminderTime.isAfter(DateTime.now())) {
      await scheduleNotification(
        id: appointmentId,
        title: '⏰ Appointment Reminder',
        body: 'Your $method session with Dr. $doctorName starts in 10 minutes!',
        scheduledTime: reminderTime,
        payload: 'appointment_reminder_$appointmentId',
      );
    }
  }

  /// Show appointment rescheduled notification
  static Future<void> showAppointmentRescheduledNotification({
    required String doctorName,
    required DateTime newTime,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '🔄 Appointment Rescheduled',
      body:
          'Your appointment with Dr. $doctorName has been moved to ${_formatDateTime(newTime)}',
      payload: 'appointment_rescheduled',
    );
  }

  /// Show appointment cancelled notification
  static Future<void> showAppointmentCancelledNotification({
    required String doctorName,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '❌ Appointment Cancelled',
      body: 'Your appointment with Dr. $doctorName has been cancelled',
      payload: 'appointment_cancelled',
    );
  }

  // ========== CHAT NOTIFICATIONS ==========

  /// Show new message notification
  static Future<void> showNewMessageNotification({
    required String senderName,
    required String message,
    required String chatId,
  }) async {
    await showNotification(
      id: chatId.hashCode,
      title: '💬 New message from $senderName',
      body: message.length > 50 ? '${message.substring(0, 50)}...' : message,
      payload: 'chat_$chatId',
    );
  }

  // ========== PAYMENT NOTIFICATIONS ==========

  /// Show payment success notification
  static Future<void> showPaymentSuccessNotification({
    required double amount,
    required String doctorName,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '💳 Payment Successful',
      body:
          'Payment of Rs. ${amount.toStringAsFixed(0)} for Dr. $doctorName confirmed',
      payload: 'payment_success',
    );
  }

  /// Show payment failed notification
  static Future<void> showPaymentFailedNotification() async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '❌ Payment Failed',
      body: 'Your payment could not be processed. Please try again.',
      payload: 'payment_failed',
    );
  }

  // ========== MARKETPLACE NOTIFICATIONS ==========

  /// Show order placed notification
  static Future<void> showOrderPlacedNotification({
    required String orderId,
    required double amount,
  }) async {
    await showNotification(
      id: orderId.hashCode,
      title: '🛒 Order Placed Successfully',
      body:
          'Your order #$orderId for Rs. ${amount.toStringAsFixed(0)} is confirmed',
      payload: 'order_$orderId',
    );
  }

  /// Show order shipped notification
  static Future<void> showOrderShippedNotification({
    required String orderId,
  }) async {
    await showNotification(
      id: orderId.hashCode,
      title: '📦 Order Shipped',
      body: 'Your order #$orderId is on its way!',
      payload: 'order_shipped_$orderId',
    );
  }

  /// Show order delivered notification
  static Future<void> showOrderDeliveredNotification({
    required String orderId,
  }) async {
    await showNotification(
      id: orderId.hashCode,
      title: '✅ Order Delivered',
      body: 'Your order #$orderId has been delivered!',
      payload: 'order_delivered_$orderId',
    );
  }

  // ========== DOCTOR NOTIFICATIONS ==========

  /// Show new appointment request for doctor
  static Future<void> showNewAppointmentRequestNotification({
    required String motherName,
    required DateTime requestedTime,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '👤 New Appointment Request',
      body:
          '$motherName requested an appointment for ${_formatDateTime(requestedTime)}',
      payload: 'new_appointment_request',
    );
  }

  /// Show appointment cancellation for doctor
  static Future<void> showAppointmentCancelledByMotherNotification({
    required String motherName,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '❌ Appointment Cancelled',
      body: '$motherName has cancelled their appointment',
      payload: 'appointment_cancelled_by_mother',
    );
  }

  // ========== HELPER METHODS ==========

  /// Format DateTime to readable string
  static String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dateToCheck = DateTime(dateTime.year, dateTime.month, dateTime.day);

    String dateStr;
    if (dateToCheck == today) {
      dateStr = 'Today';
    } else if (dateToCheck == tomorrow) {
      dateStr = 'Tomorrow';
    } else {
      dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }

    final hour = dateTime.hour > 12 ? dateTime.hour - 12 : dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$dateStr at $hour:$minute $period';
  }
}
