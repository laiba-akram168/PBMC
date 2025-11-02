import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Utility class for managing FCM (Firebase Cloud Messaging) tokens
class FcmUtils {
  /// Save the FCM token to Firestore for the current user
  ///
  /// [roleCollection] - The Firestore collection to save the token to
  /// - 'users' for mothers/regular users
  /// - 'Doctors' for doctors
  /// - 'mother-profiles' for mother profiles
  static Future<void> saveToken({required String roleCollection}) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('⚠️ WARNING: No user logged in, cannot save FCM token');
        return;
      }

      // Get the FCM token from Firebase Messaging
      final fcmToken = await FirebaseMessaging.instance.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        print('⚠️ WARNING: FCM token is null or empty');
        return;
      }

      // Save the token to Firestore
      await FirebaseFirestore.instance
          .collection(roleCollection)
          .doc(user.uid)
          .update({
        'fcmToken': fcmToken,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ FCM token saved successfully for user ${user.uid} in $roleCollection');
    } catch (e) {
      print('❌ ERROR saving FCM token: $e');
      // Don't throw error - FCM token saving failure shouldn't block login
    }
  }

  /// Refresh the FCM token and save it to Firestore
  /// Call this when the app starts or token is refreshed
  static Future<void> refreshToken({required String roleCollection}) async {
    try {
      // Delete the old token
      await FirebaseMessaging.instance.deleteToken();

      // Get a new token
      final newToken = await FirebaseMessaging.instance.getToken();

      if (newToken == null || newToken.isEmpty) {
        print('⚠️ WARNING: Could not refresh FCM token');
        return;
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('⚠️ WARNING: No user logged in, cannot refresh FCM token');
        return;
      }

      // Save the new token
      await FirebaseFirestore.instance
          .collection(roleCollection)
          .doc(user.uid)
          .update({
        'fcmToken': newToken,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ FCM token refreshed successfully');
    } catch (e) {
      print('❌ ERROR refreshing FCM token: $e');
    }
  }

  /// Remove FCM token from Firestore (call on logout)
  static Future<void> removeToken({required String roleCollection}) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance
          .collection(roleCollection)
          .doc(user.uid)
          .update({
        'fcmToken': FieldValue.delete(),
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ FCM token removed successfully');
    } catch (e) {
      print('❌ ERROR removing FCM token: $e');
    }
  }

  /// Get the current FCM token
  static Future<String?> getToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      print('❌ ERROR getting FCM token: $e');
      return null;
    }
  }
}
