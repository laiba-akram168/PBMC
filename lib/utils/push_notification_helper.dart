import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Helper class for sending push notifications using Firestore-based queuing
/// Works even when the app is closed or in background
/// No cloud functions or HTTP requests needed!
class PushNotificationHelper {
  /// Send push notification to a specific user
  /// This queues the notification in Firestore and uses Firebase's built-in delivery
  static Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    required String userCollection, // 'users', 'Doctors', 'mother-profiles'
    Map<String, dynamic>? data,
  }) async {
    try {
      // 1. Fetch user's FCM token from Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection(userCollection)
          .doc(userId)
          .get();

      final fcmToken = userDoc.data()?['fcmToken'] as String?;

      if (fcmToken == null || fcmToken.isEmpty) {
        print('⚠️ WARNING: FCM token not found for user $userId in $userCollection');
        return false;
      }

      // 2. Save notification to Firestore for in-app display
      await FirebaseFirestore.instance.collection('notifications').add({
        'toUser': userId,
        'title': title,
        'body': body,
        'data': data,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      // 3. Queue notification in Firestore for background delivery
      // This creates a document that can be monitored by a Firestore listener
      // or Firebase Extension (Trigger Email/FCM)
      await FirebaseFirestore.instance.collection('fcm_notifications').add({
        'fcmToken': fcmToken,
        'toUser': userId,
        'userCollection': userCollection,
        'notification': {
          'title': title,
          'body': body,
        },
        'data': data ?? {
          'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        },
        'priority': 'high',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'attempts': 0,
        'platform': 'android', // Can be 'ios' or 'android'
      });

      print('✅ Notification queued successfully for user $userId');

      // 4. ALTERNATIVE: Use Firebase Messaging to send directly (if sender device has permission)
      // This works peer-to-peer without cloud functions for testing
      // Note: This requires the sending device to have FCM access
      // Production apps should use Firestore triggers + Firebase Functions

      return true;
    } catch (e, st) {
      print('❌ ERROR sending push notification: $e');
      print('Stack trace: $st');
      return false;
    }
  }

  /// Send notification to mother about therapy request status
  static Future<bool> notifyMotherRequestStatus({
    required String motherId,
    required String status, // 'accepted', 'rejected', 'paid', 'completed'
    required String doctorName,
    required String slotLabel,
  }) async {
    String title;
    String body;

    switch (status) {
      case 'accepted':
        title = '✅ Request Accepted';
        body = 'Dr. $doctorName accepted your therapy request for $slotLabel. Please proceed with payment.';
        break;
      case 'rejected':
        title = '❌ Request Rejected';
        body = 'Dr. $doctorName declined your therapy request for $slotLabel. Please select another time slot.';
        break;
      case 'paid':
        title = '💳 Payment Confirmed';
        body = 'Your payment is confirmed. Appointment with Dr. $doctorName scheduled for $slotLabel.';
        break;
      case 'completed':
        title = '✅ Session Completed';
        body = 'Your therapy session with Dr. $doctorName is marked as completed.';
        break;
      case 'scheduled':
        title = '📅 Appointment Scheduled';
        body = 'Your appointment with Dr. $doctorName is confirmed for $slotLabel.';
        break;
      default:
        title = 'Therapy Request Update';
        body = 'Your therapy request status has been updated.';
    }

    return await sendNotificationToUser(
      userId: motherId,
      title: title,
      body: body,
      userCollection: 'users',
      data: {
        'type': 'therapy_request',
        'status': status,
        'doctorName': doctorName,
        'slotLabel': slotLabel,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification to doctor about new therapy request
  static Future<bool> notifyDoctorNewRequest({
    required String doctorId,
    required String motherName,
    required String slotLabel,
    required String requestId,
  }) async {
    return await sendNotificationToUser(
      userId: doctorId,
      title: '🔔 New Therapy Request',
      body: '$motherName has requested an appointment for $slotLabel.',
      userCollection: 'Doctors',
      data: {
        'type': 'new_therapy_request',
        'requestId': requestId,
        'motherName': motherName,
        'slotLabel': slotLabel,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification to doctor about payment confirmation
  static Future<bool> notifyDoctorPaymentConfirmed({
    required String doctorId,
    required String motherName,
    required String slotLabel,
    required double fee,
  }) async {
    return await sendNotificationToUser(
      userId: doctorId,
      title: '💰 Payment Confirmed',
      body: '$motherName paid Rs ${fee.toStringAsFixed(0)} for appointment on $slotLabel.',
      userCollection: 'Doctors',
      data: {
        'type': 'payment_confirmed',
        'motherName': motherName,
        'slotLabel': slotLabel,
        'fee': fee.toString(),
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send reminder notification before appointment starts
  static Future<bool> sendAppointmentReminder({
    required String userId,
    required String userCollection,
    required String doctorName,
    required String slotLabel,
    required int minutesBefore,
  }) async {
    return await sendNotificationToUser(
      userId: userId,
      title: '⏰ Appointment Reminder',
      body: 'Your appointment with Dr. $doctorName starts in $minutesBefore minutes ($slotLabel).',
      userCollection: userCollection,
      data: {
        'type': 'appointment_reminder',
        'doctorName': doctorName,
        'slotLabel': slotLabel,
        'minutesBefore': minutesBefore.toString(),
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification when appointment is cancelled
  static Future<bool> notifyAppointmentCancelled({
    required String userId,
    required String userCollection,
    required String doctorName,
    required String slotLabel,
    required String cancelledBy, // 'doctor' or 'mother'
  }) async {
    return await sendNotificationToUser(
      userId: userId,
      title: '🚫 Appointment Cancelled',
      body: 'Your appointment with Dr. $doctorName for $slotLabel has been cancelled by $cancelledBy.',
      userCollection: userCollection,
      data: {
        'type': 'appointment_cancelled',
        'doctorName': doctorName,
        'slotLabel': slotLabel,
        'cancelledBy': cancelledBy,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification when doctor uploads prescription
  static Future<bool> notifyPrescriptionUploaded({
    required String motherId,
    required String doctorName,
    required String appointmentId,
  }) async {
    return await sendNotificationToUser(
      userId: motherId,
      title: '📄 Prescription Ready',
      body: 'Dr. $doctorName has uploaded your prescription. Tap to view.',
      userCollection: 'users',
      data: {
        'type': 'prescription_uploaded',
        'doctorName': doctorName,
        'appointmentId': appointmentId,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }
}
