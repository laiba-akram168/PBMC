import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

/// Direct FCM notification service using Firebase Admin REST API v1
/// No cloud functions needed - uses service account credentials
class FcmNotificationService {
  // Your Firebase project ID
  static const String _projectId = 'pbmc-fd391';

  // FCM v1 API endpoint
  static String get _fcmEndpoint =>
      'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send';

  /// Get OAuth2 access token using service account
  ///
  /// IMPORTANT: You need to create a service account in Firebase Console:
  /// 1. Go to Firebase Console -> Project Settings -> Service Accounts
  /// 2. Click "Generate New Private Key"
  /// 3. Save the JSON file to your assets folder
  /// 4. Update the path in _getAccessToken method
  static Future<String?> _getAccessToken() async {
    try {
      // TODO: Add your service account JSON to assets/firebase_service_account.json
      // For now, we'll use a simpler approach with Firestore + Cloud Messaging       dependencies:
      

      // This is a placeholder - in production you should:
      // 1. Store service account in secure backend
      // 2. Create a simple backend endpoint that sends FCM
      // 3. Or use Firestore triggers with Firebase Functions (simpler than HTTP functions)

      return null;
    } catch (e) {
      print('❌ Error getting access token: $e');
      return null;
    }
  }

  /// Send notification using direct FCM API v1
  /// This requires an OAuth2 access token from service account
  static Future<bool> sendNotificationDirect({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      final accessToken = await _getAccessToken();
      if (accessToken == null) {
        print('⚠️ No access token available');
        return false;
      }

      final response = await http.post(
        Uri.parse(_fcmEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'message': {
            'token': fcmToken,
            'notification': {
              'title': title,
              'body': body,
            },
            'data': data ?? {},
            'android': {
              'priority': 'high',
              'notification': {
                'sound': 'default',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              },
            },
            'apns': {
              'payload': {
                'aps': {
                  'sound': 'default',
                  'badge': 1,
                },
              },
            },
          },
        }),
      );

      if (response.statusCode == 200) {
        print('✅ Notification sent successfully via FCM v1 API');
        return true;
      } else {
        print('❌ Failed to send notification: ${response.statusCode}');
        print('Response: ${response.body}');
        return false;
      }
    } catch (e, st) {
      print('❌ Error sending notification: $e');
      print('Stack trace: $st');
      return false;
    }
  }

  /// RECOMMENDED APPROACH: Queue notification in Firestore
  /// Then use Firestore triggers (Firebase Functions) to send FCM
  /// This is more reliable and doesn't require managing OAuth tokens
  static Future<bool> queueNotification({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, String>? data,
    String? userId,
  }) async {
    try {
      // Add to a "pending_notifications" collection
      // Firebase Functions (triggered on write) will pick this up and send FCM
      await FirebaseFirestore.instance.collection('pending_notifications').add({
        'fcmToken': fcmToken,
        'title': title,
        'body': body,
        'data': data ?? {},
        'userId': userId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'attempts': 0,
      });

      print('✅ Notification queued successfully');
      return true;
    } catch (e, st) {
      print('❌ Error queuing notification: $e');
      print('Stack trace: $st');
      return false;
    }
  }

  /// Send push notification to a specific user
  static Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    required String userCollection, // 'users', 'Doctors', etc.
    Map<String, String>? data,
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

      // 3. Queue notification for background processing
      // This avoids the need for direct HTTP calls from Flutter
      return await queueNotification(
        fcmToken: fcmToken,
        title: title,
        body: body,
        data: data,
        userId: userId,
      );
    } catch (e, st) {
      print('❌ ERROR sending notification to user: $e');
      print('Stack trace: $st');
      return false;
    }
  }
}
