import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'local_notification_service.dart';

/// Service to manage appointment reminders and video/audio call notifications
class AppointmentReminderService {
  static const String _lastSyncKey = 'appointment_reminder_last_sync';

  // Notification ID ranges for different reminder types
  static const int _reminderBaseId = 100000; // 10 min before
  static const int _startBaseId = 200000; // At appointment time
  static const int _fiveMinBaseId = 300000; // 5 min before

  /// Schedule all reminders for a specific appointment
  static Future<void> scheduleAppointmentReminders({
    required String appointmentId,
    required String otherPartyName,
    required DateTime appointmentTime,
    required String sessionType, // 'audio' or 'video'
    required bool isDoctor,
  }) async {
    try {
      final now = DateTime.now();

      // Generate unique IDs based on appointment ID hash
      final idHash = appointmentId.hashCode.abs() % 100000;
      final reminderId = _reminderBaseId + idHash;
      final startId = _startBaseId + idHash;
      final fiveMinId = _fiveMinBaseId + idHash;

      final roleText = isDoctor ? 'patient' : 'doctor';
      final sessionLabel = sessionType == 'video' ? 'Video' : 'Audio';

      // Schedule 10-minute reminder
      final tenMinBefore = appointmentTime.subtract(const Duration(minutes: 10));
      if (tenMinBefore.isAfter(now)) {
        await LocalNotificationService.scheduleNotification(
          id: reminderId,
          title: '⏰ $sessionLabel Call in 10 minutes',
          body: 'Your $sessionLabel consultation with $otherPartyName starts soon. Get ready!',
          scheduledTime: tenMinBefore,
          payload: 'appointment_reminder_$appointmentId',
        );
        log('[APPT_REMINDER] Scheduled 10-min reminder for $appointmentId at $tenMinBefore');
      }

      // Schedule 5-minute reminder
      final fiveMinBefore = appointmentTime.subtract(const Duration(minutes: 5));
      if (fiveMinBefore.isAfter(now)) {
        await LocalNotificationService.scheduleNotification(
          id: fiveMinId,
          title: '📞 $sessionLabel Call in 5 minutes!',
          body: 'Almost time! Your session with $otherPartyName is about to start.',
          scheduledTime: fiveMinBefore,
          payload: 'appointment_5min_$appointmentId',
        );
        log('[APPT_REMINDER] Scheduled 5-min reminder for $appointmentId at $fiveMinBefore');
      }

      // Schedule notification at appointment time
      if (appointmentTime.isAfter(now)) {
        await LocalNotificationService.scheduleNotification(
          id: startId,
          title: '🎥 $sessionLabel Call Starting Now!',
          body: 'Tap to join your $sessionLabel consultation with $otherPartyName',
          scheduledTime: appointmentTime,
          payload: 'appointment_start_$appointmentId',
        );
        log('[APPT_REMINDER] Scheduled start notification for $appointmentId at $appointmentTime');
      }
    } catch (e) {
      log('[APPT_REMINDER] Error scheduling reminders: $e');
    }
  }

  /// Cancel all reminders for a specific appointment
  static Future<void> cancelAppointmentReminders(String appointmentId) async {
    try {
      final idHash = appointmentId.hashCode.abs() % 100000;

      await LocalNotificationService.cancelNotification(_reminderBaseId + idHash);
      await LocalNotificationService.cancelNotification(_startBaseId + idHash);
      await LocalNotificationService.cancelNotification(_fiveMinBaseId + idHash);

      log('[APPT_REMINDER] Cancelled all reminders for $appointmentId');
    } catch (e) {
      log('[APPT_REMINDER] Error cancelling reminders: $e');
    }
  }

  /// Sync and schedule reminders for all upcoming appointments
  /// Call this on app startup and when user logs in
  static Future<void> syncUpcomingAppointments() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final prefs = await SharedPreferences.getInstance();
      final role = prefs.getString('role') ?? '';

      final now = DateTime.now();
      final twoDaysLater = now.add(const Duration(days: 2));

      log('[APPT_REMINDER] Syncing upcoming appointments for role: $role');

      // Query appointments based on role
      Query<Map<String, dynamic>> query;
      bool isDoctor = false;

      if (role == 'doctor') {
        isDoctor = true;
        query = FirebaseFirestore.instance
            .collection('appointments')
            .where('doctorId', isEqualTo: user.uid)
            .where('status', whereIn: ['confirmed', 'scheduled', 'pending']);
      } else {
        // Mother/Patient
        query = FirebaseFirestore.instance
            .collection('appointments')
            .where('motherId', isEqualTo: user.uid)
            .where('status', whereIn: ['confirmed', 'scheduled', 'pending']);
      }

      final snapshot = await query.get();
      int scheduledCount = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();

        // Parse appointment time
        DateTime? appointmentTime;

        if (data['appointmentDate'] != null) {
          if (data['appointmentDate'] is Timestamp) {
            appointmentTime = (data['appointmentDate'] as Timestamp).toDate();
          } else if (data['slotStart'] != null) {
            // Try parsing from slotStart if appointmentDate doesn't have time
            final dateStr = data['appointmentDate'].toString();
            final slotStart = data['slotStart'].toString();
            try {
              // Parse date and time
              final dateParts = dateStr.split('-');
              final timeParts = slotStart.split(':');
              if (dateParts.length >= 3 && timeParts.length >= 2) {
                appointmentTime = DateTime(
                  int.parse(dateParts[0]),
                  int.parse(dateParts[1]),
                  int.parse(dateParts[2]),
                  int.parse(timeParts[0]),
                  int.parse(timeParts[1]),
                );
              }
            } catch (_) {}
          }
        }

        // Skip if no valid time or appointment is in the past or too far in future
        if (appointmentTime == null ||
            appointmentTime.isBefore(now) ||
            appointmentTime.isAfter(twoDaysLater)) {
          continue;
        }

        // Get other party name and session type
        final otherPartyName = isDoctor
            ? (data['motherName'] ?? 'Patient')
            : (data['doctorName'] ?? 'Doctor');
        final sessionType = (data['method'] ?? data['sessionType'] ?? 'audio').toString().toLowerCase();

        await scheduleAppointmentReminders(
          appointmentId: doc.id,
          otherPartyName: otherPartyName,
          appointmentTime: appointmentTime,
          sessionType: sessionType.contains('video') ? 'video' : 'audio',
          isDoctor: isDoctor,
        );
        scheduledCount++;
      }

      // Save sync timestamp
      await prefs.setInt(_lastSyncKey, now.millisecondsSinceEpoch);

      log('[APPT_REMINDER] Synced $scheduledCount upcoming appointments');
    } catch (e) {
      log('[APPT_REMINDER] Error syncing appointments: $e');
    }
  }

  /// Show immediate notification that a call is available
  static Future<void> showCallAvailableNotification({
    required String appointmentId,
    required String otherPartyName,
    required String sessionType,
  }) async {
    final sessionLabel = sessionType == 'video' ? 'Video' : 'Audio';

    await LocalNotificationService.showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '📞 $sessionLabel Call Available',
      body: 'Your $sessionLabel consultation with $otherPartyName is ready. Tap to join!',
      payload: 'call_available_$appointmentId',
    );
  }

  /// Show notification when the other party joins the call
  static Future<void> showOtherPartyJoinedNotification({
    required String otherPartyName,
    required String sessionType,
  }) async {
    final sessionLabel = sessionType == 'video' ? 'Video' : 'Audio';

    await LocalNotificationService.showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '✅ $otherPartyName Joined',
      body: '$otherPartyName has joined the $sessionLabel call. Join now!',
      payload: 'party_joined',
    );
  }

  /// Schedule a single appointment reminder (call when booking)
  static Future<void> onAppointmentBooked({
    required String appointmentId,
    required String doctorName,
    required DateTime appointmentTime,
    required String sessionType,
  }) async {
    // Show immediate confirmation
    await LocalNotificationService.showAppointmentBookedNotification(
      doctorName: doctorName,
      appointmentTime: appointmentTime,
    );

    // Schedule reminders
    await scheduleAppointmentReminders(
      appointmentId: appointmentId,
      otherPartyName: doctorName,
      appointmentTime: appointmentTime,
      sessionType: sessionType,
      isDoctor: false,
    );
  }

  /// Cancel reminders when appointment is cancelled
  static Future<void> onAppointmentCancelled({
    required String appointmentId,
    required String otherPartyName,
  }) async {
    await cancelAppointmentReminders(appointmentId);

    await LocalNotificationService.showAppointmentCancelledNotification(
      doctorName: otherPartyName,
    );
  }
}
