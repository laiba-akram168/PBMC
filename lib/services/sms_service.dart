import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Service for sending SMS notifications via Twilio API
class SmsService {
  static const String _accountSid = 'YOUR_TWILIO_ACCOUNT_SID';
  static const String _authToken = 'YOUR_TWILIO_AUTH_TOKEN';
  static const String _twilioPhoneNumber =
      'YOUR_TWILIO_PHONE_NUMBER'; // e.g., '+1234567890'

  static Future<bool> sendBookingConfirmationSms({
    required String motherId,
    required String doctorName,
    required String appointmentDate,
    required String appointmentTime,
    required String method,
  }) async {
    try {
      log('📱 [SMS] Fetching mother phone number...');

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      if (!userDoc.exists) {
        log('❌ [SMS] Mother user document not found');
        return false;
      }

      final phoneNumber = userDoc.data()?['phone'] as String?;

      if (phoneNumber == null || phoneNumber.isEmpty) {
        log('❌ [SMS] Phone number not found for mother');
        return false;
      }

      log('📱 [SMS] Phone number found: $phoneNumber');

      // Format phone number (ensure it starts with country code)
      String formattedPhone = phoneNumber.trim();
      if (!formattedPhone.startsWith('+')) {
        // Assuming Pakistani numbers, adjust country code as needed
        if (formattedPhone.startsWith('0')) {
          formattedPhone = '+92${formattedPhone.substring(1)}';
        } else {
          formattedPhone = '+92$formattedPhone';
        }
      }

      log('📱 [SMS] Formatted phone: $formattedPhone');

      // Compose SMS message
      final message =
          '''
✅ Appointment Confirmed!

Doctor: Dr. $doctorName
Date: $appointmentDate
Time: $appointmentTime
Method: $method

Your therapy session has been successfully booked. You will receive a notification before your appointment.

PBMC - Postpartum Care
''';

      final success = await _sendTwilioSms(
        to: formattedPhone,
        message: message,
      );

      if (success) {
        log(
          '✅ [SMS] Booking confirmation sent successfully to $formattedPhone',
        );
      } else {
        log('❌ [SMS] Failed to send booking confirmation');
      }

      return success;
    } catch (e, stackTrace) {
      log('❌ [SMS] Error sending booking confirmation: $e');
      log('Stack trace: $stackTrace');
      return false;
    }
  }

  static Future<bool> sendRescheduleNotificationSms({
    required String motherId,
    required String doctorName,
    required String newDate,
    required String newTime,
  }) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      if (!userDoc.exists) return false;

      final phoneNumber = userDoc.data()?['phone'] as String?;
      if (phoneNumber == null || phoneNumber.isEmpty) return false;

      String formattedPhone = phoneNumber.trim();
      if (!formattedPhone.startsWith('+')) {
        if (formattedPhone.startsWith('0')) {
          formattedPhone = '+92${formattedPhone.substring(1)}';
        } else {
          formattedPhone = '+92$formattedPhone';
        }
      }

      final message =
          '''
🔄 Appointment Rescheduled

Doctor: Dr. $doctorName
New Date: $newDate
New Time: $newTime

Your therapy session has been rescheduled. Please check the app for details.

PBMC - Postpartum Care
''';

      return await _sendTwilioSms(to: formattedPhone, message: message);
    } catch (e) {
      log('❌ [SMS] Error sending reschedule notification: $e');
      return false;
    }
  }

  /// Send cancellation notification SMS
  static Future<bool> sendCancellationNotificationSms({
    required String motherId,
    required String doctorName,
    required String appointmentDate,
  }) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      if (!userDoc.exists) return false;

      final phoneNumber = userDoc.data()?['phone'] as String?;
      if (phoneNumber == null || phoneNumber.isEmpty) return false;

      String formattedPhone = phoneNumber.trim();
      if (!formattedPhone.startsWith('+')) {
        if (formattedPhone.startsWith('0')) {
          formattedPhone = '+92${formattedPhone.substring(1)}';
        } else {
          formattedPhone = '+92$formattedPhone';
        }
      }

      final message =
          '''
❌ Appointment Cancelled

Doctor: Dr. $doctorName
Date: $appointmentDate

Your therapy session has been cancelled. Please book a new appointment if needed.

PBMC - Postpartum Care
''';

      return await _sendTwilioSms(to: formattedPhone, message: message);
    } catch (e) {
      log('❌ [SMS] Error sending cancellation notification: $e');
      return false;
    }
  }

  /// Internal method to send SMS via Twilio API
  static Future<bool> _sendTwilioSms({
    required String to,
    required String message,
  }) async {
    try {
      // Check if Twilio is configured
      if (_accountSid == 'YOUR_TWILIO_ACCOUNT_SID' ||
          _authToken == 'YOUR_TWILIO_AUTH_TOKEN' ||
          _twilioPhoneNumber == 'YOUR_TWILIO_PHONE_NUMBER') {
        log(
          '⚠️ [SMS] Twilio not configured. Please update credentials in sms_service.dart',
        );
        log('📱 [SMS] Would have sent to $to: $message');
        // Return true in development to not block the flow
        return true;
      }

      final url = Uri.parse(
        'https://api.twilio.com/2010-04-01/Accounts/$_accountSid/Messages.json',
      );

      final credentials = base64Encode(utf8.encode('$_accountSid:$_authToken'));

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'From': _twilioPhoneNumber, 'To': to, 'Body': message},
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        log('✅ [SMS] Twilio response: ${responseData['sid']}');
        return true;
      } else {
        log('❌ [SMS] Twilio error (${response.statusCode}): ${response.body}');
        return false;
      }
    } catch (e, stackTrace) {
      log('❌ [SMS] Twilio API error: $e');
      log('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Format phone number to international format
  static String formatPhoneNumber(String phone, {String countryCode = '+92'}) {
    String cleaned = phone.trim();
    if (cleaned.startsWith('+')) return cleaned;
    if (cleaned.startsWith('0')) {
      return '$countryCode${cleaned.substring(1)}';
    }
    return '$countryCode$cleaned';
  }
}
