import 'dart:developer';
import 'package:shared_preferences/shared_preferences.dart';
import 'local_notification_service.dart';

/// Service to manage daily health check-in reminder preferences
class HealthCheckinReminderService {
  static const String _enabledKey = 'health_checkin_reminder_enabled';
  static const String _hourKey = 'health_checkin_reminder_hour';
  static const String _minuteKey = 'health_checkin_reminder_minute';

  // Default reminder time: 9:00 AM
  static const int defaultHour = 9;
  static const int defaultMinute = 0;

  /// Check if reminders are enabled
  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  /// Get the scheduled reminder hour
  static Future<int> getHour() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_hourKey) ?? defaultHour;
  }

  /// Get the scheduled reminder minute
  static Future<int> getMinute() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_minuteKey) ?? defaultMinute;
  }

  /// Get the full reminder time as a map
  static Future<Map<String, dynamic>> getReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'enabled': prefs.getBool(_enabledKey) ?? false,
      'hour': prefs.getInt(_hourKey) ?? defaultHour,
      'minute': prefs.getInt(_minuteKey) ?? defaultMinute,
    };
  }

  /// Enable reminders and schedule the notification
  static Future<void> enableReminder({
    required int hour,
    required int minute,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, true);
      await prefs.setInt(_hourKey, hour);
      await prefs.setInt(_minuteKey, minute);

      // Schedule the notification
      await LocalNotificationService.scheduleDailyHealthCheckinReminder(
        hour: hour,
        minute: minute,
      );

      log('[HEALTH_REMINDER] Reminder enabled for $hour:${minute.toString().padLeft(2, '0')}');
    } catch (e) {
      log('[HEALTH_REMINDER] Error enabling reminder: $e');
      rethrow;
    }
  }

  /// Disable reminders and cancel the notification
  static Future<void> disableReminder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, false);

      // Cancel the notification
      await LocalNotificationService.cancelDailyHealthCheckinReminder();

      log('[HEALTH_REMINDER] Reminder disabled');
    } catch (e) {
      log('[HEALTH_REMINDER] Error disabling reminder: $e');
      rethrow;
    }
  }

  /// Update the reminder time (only if enabled)
  static Future<void> updateReminderTime({
    required int hour,
    required int minute,
  }) async {
    final enabled = await isEnabled();
    if (enabled) {
      await enableReminder(hour: hour, minute: minute);
    } else {
      // Just save the time preference without scheduling
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_hourKey, hour);
      await prefs.setInt(_minuteKey, minute);
    }
  }

  /// Initialize reminders on app startup (call this in main.dart)
  /// Re-schedules the reminder if it was previously enabled
  static Future<void> initializeOnStartup() async {
    try {
      final settings = await getReminderSettings();
      final enabled = settings['enabled'] as bool;
      final hour = settings['hour'] as int;
      final minute = settings['minute'] as int;

      if (enabled) {
        await LocalNotificationService.scheduleDailyHealthCheckinReminder(
          hour: hour,
          minute: minute,
        );
        log('[HEALTH_REMINDER] Reminder re-scheduled on startup for $hour:${minute.toString().padLeft(2, '0')}');
      }
    } catch (e) {
      log('[HEALTH_REMINDER] Error initializing on startup: $e');
    }
  }
}
