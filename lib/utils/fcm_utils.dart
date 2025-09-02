import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../service/notification_service.dart';

class FcmUtils {
  /// Save or refresh current device token under the correct collection
  /// Set [roleCollection] to 'Doctors' for doctor app, 'users' (or 'Mothers') for mother app.
  static Future<void> saveToken({required String roleCollection}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final token = await NotificationService.instance.getToken();
    if (token == null) return;

    await FirebaseFirestore.instance.collection(roleCollection).doc(uid).set(
      {'fcmToken': token, 'fcmUpdatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );

    // Keep token fresh
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      await FirebaseFirestore.instance.collection(roleCollection).doc(uid).set(
        {'fcmToken': newToken, 'fcmUpdatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    });
  }

  /// Fetch a user's token by uid from a specific collection
  static Future<String?> getTokenForUid({
    required String roleCollection,
    required String uid,
  }) async {
    final doc = await FirebaseFirestore.instance.collection(roleCollection).doc(uid).get();
    return doc.data()?['fcmToken'] as String?;
  }
}