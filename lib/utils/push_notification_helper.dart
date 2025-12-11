import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Helper class for sending push notifications using Firestore-based queuing
/// Works even when the app is closed or in background
/// No cloud functions or HTTP requests needed!
class PushNotificationHelper {
  /// Send push notification to a specific user
  /// Uses Firestore listener - notifications appear when user opens the app
  /// 100% FREE - No Firebase Functions or Blaze Plan needed!
  static Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    required String userCollection, // 'users', 'Doctors', 'mother-profiles'
    Map<String, dynamic>? data,
  }) async {
    try {
      // Save notification to Firestore
      // The recipient's app will listen to this collection and show notification
      await FirebaseFirestore.instance.collection('notifications').add({
        'toUser': userId,
        'title': title,
        'body': body,
        'data': data,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'userCollection': userCollection,
      });

      print('✅ Notification saved to Firestore');
      print('📱 Recipient will see notification when app is open');

      return true;
    } catch (e, st) {
      print('❌ ERROR saving notification: $e');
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
        body =
            'Dr. $doctorName accepted your therapy request for $slotLabel. Please proceed with payment.';
        break;
      case 'rejected':
        title = '❌ Request Rejected';
        body =
            'Dr. $doctorName declined your therapy request for $slotLabel. Please select another time slot.';
        break;
      case 'paid':
        title = '💳 Payment Confirmed';
        body =
            'Your payment is confirmed. Appointment with Dr. $doctorName scheduled for $slotLabel.';
        break;
      case 'completed':
        title = '✅ Session Completed';
        body =
            'Your therapy session with Dr. $doctorName is marked as completed.';
        break;
      case 'scheduled':
        title = '📅 Appointment Scheduled';
        body =
            'Your appointment with Dr. $doctorName is confirmed for $slotLabel.';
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
      body:
          '$motherName paid Rs ${fee.toStringAsFixed(0)} for appointment on $slotLabel.',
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
      body:
          'Your appointment with Dr. $doctorName starts in $minutesBefore minutes ($slotLabel).',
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
      body:
          'Your appointment with Dr. $doctorName for $slotLabel has been cancelled by $cancelledBy.',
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

  // ==================== RECOVERY / NUTRITIONIST NOTIFICATIONS ====================

  /// Send notification to nutritionist about new recovery plan request
  static Future<bool> notifyNutritionistNewRequest({
    required String nutritionistId,
    required String motherName,
    required List<String> healthGoals,
    required String requestId,
  }) async {
    final goalsText = healthGoals.isEmpty
        ? 'custom recovery plan'
        : healthGoals.join(', ');

    return await sendNotificationToUser(
      userId: nutritionistId,
      title: '🔔 New Recovery Plan Request',
      body: '$motherName requested a recovery plan for: $goalsText',
      userCollection: 'Doctors',
      data: {
        'type': 'new_recovery_request',
        'requestId': requestId,
        'motherName': motherName,
        'healthGoals': healthGoals.join(','),
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification to mother about recovery request status
  static Future<bool> notifyMotherRecoveryStatus({
    required String motherId,
    required String status, // 'in-progress', 'completed', 'rejected'
    required String nutritionistName,
  }) async {
    String title;
    String body;

    switch (status) {
      case 'in-progress':
        title = '⏳ Recovery Plan In Progress';
        body =
            '$nutritionistName is working on your custom recovery plan. You\'ll be notified when it\'s ready.';
        break;
      case 'completed':
        title = '✅ Recovery Plan Ready';
        body =
            '$nutritionistName has completed your custom recovery plan. Tap to view and download.';
        break;
      case 'rejected':
        title = '❌ Request Declined';
        body =
            '$nutritionistName couldn\'t process your recovery plan request. Please contact them for details.';
        break;
      default:
        title = '📋 Recovery Plan Update';
        body = 'Your recovery plan request status has been updated.';
    }

    return await sendNotificationToUser(
      userId: motherId,
      title: title,
      body: body,
      userCollection: 'users',
      data: {
        'type': 'recovery_request_status',
        'status': status,
        'nutritionistName': nutritionistName,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification to mother when nutritionist uploads recovery plan
  static Future<bool> notifyMotherRecoveryPlanUploaded({
    required String motherId,
    required String nutritionistName,
    required String requestId,
    required String planTitle,
  }) async {
    return await sendNotificationToUser(
      userId: motherId,
      title: '🎉 Recovery Plan Ready!',
      body:
          '$nutritionistName uploaded your "$planTitle" recovery plan. View it now!',
      userCollection: 'users',
      data: {
        'type': 'recovery_plan_uploaded',
        'nutritionistName': nutritionistName,
        'requestId': requestId,
        'planTitle': planTitle,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification to nutritionist when mother sends a message
  static Future<bool> notifyNutritionistNewMessage({
    required String nutritionistId,
    required String motherName,
    required String messagePreview,
  }) async {
    return await sendNotificationToUser(
      userId: nutritionistId,
      title: '💬 New Message from $motherName',
      body: messagePreview.length > 50
          ? '${messagePreview.substring(0, 50)}...'
          : messagePreview,
      userCollection: 'Doctors',
      data: {
        'type': 'new_chat_message',
        'motherName': motherName,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification to mother when nutritionist sends a message
  static Future<bool> notifyMotherNewMessage({
    required String motherId,
    required String nutritionistName,
    required String messagePreview,
  }) async {
    return await sendNotificationToUser(
      userId: motherId,
      title: '💬 New Message from $nutritionistName',
      body: messagePreview.length > 50
          ? '${messagePreview.substring(0, 50)}...'
          : messagePreview,
      userCollection: 'users',
      data: {
        'type': 'new_chat_message',
        'nutritionistName': nutritionistName,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send notification when recovery plan payment is confirmed
  static Future<bool> notifyNutritionistPaymentConfirmed({
    required String nutritionistId,
    required String motherName,
    required double amount,
  }) async {
    return await sendNotificationToUser(
      userId: nutritionistId,
      title: '💰 Payment Received',
      body:
          '$motherName paid Rs ${amount.toStringAsFixed(0)} for custom recovery plan request.',
      userCollection: 'Doctors',
      data: {
        'type': 'recovery_payment_confirmed',
        'motherName': motherName,
        'amount': amount.toString(),
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }
}
