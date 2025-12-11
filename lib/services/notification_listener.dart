import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/local_notify.dart';

/// Listens to Firestore notifications and shows local notifications
/// 100% FREE - No Firebase Functions needed!
class NotificationListener {
  static Stream<QuerySnapshot>? _notificationStream;

  /// Start listening to notifications for the current user
  static void startListening() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('⚠️ No user logged in, cannot start notification listener');
      return;
    }

    print('✅ Starting notification listener for user ${user.uid}');

    // Listen to new notifications for this user
    _notificationStream = FirebaseFirestore.instance
        .collection('notifications')
        .where('toUser', isEqualTo: user.uid)
        .where('read', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots();

    _notificationStream!.listen(
      (snapshot) {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data() as Map<String, dynamic>;
            final title = data['title'] as String? ?? 'New Notification';
            final body = data['body'] as String? ?? '';

            print('📱 New notification received: $title');

            // Show local notification
            LocalNotify.showInstant(title: title, body: body);

            // Mark as read
            change.doc.reference.update({'read': true});
          }
        }
      },
      onError: (error) {
        print('❌ Error listening to notifications: $error');
      },
    );
  }

  /// Stop listening to notifications
  static void stopListening() {
    _notificationStream = null;
    print('🛑 Stopped notification listener');
  }
}
