
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/core/local_notify.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications'), backgroundColor: PBMCTheme.cardColor),
      body: PBMCTheme.buildBackground(
        child: NotificationListenerWidget(userId: uid),
      ),
    );
  }

}

class NotificationListenerWidget extends StatefulWidget {
  final String? userId;
  const NotificationListenerWidget({Key? key, required this.userId}) : super(key: key);

  @override
  State<NotificationListenerWidget> createState() => _NotificationListenerWidgetState();
}

class _NotificationListenerWidgetState extends State<NotificationListenerWidget> {
  List<String> _shownIds = [];

  @override
  Widget build(BuildContext context) {
    if (widget.userId == null) {
      return const Center(child: Text('Not logged in'));
    }
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: widget.userId)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snap.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('No notifications'));

        // Show local notification for new items
        for (final d in docs) {
          final id = d.id;
          if (!_shownIds.contains(id)) {
            final m = d.data() as Map<String, dynamic>;
            final title = m['title'] ?? 'Update';
            final body = m['body'] ?? '';
            Future.microtask(() async {
              await LocalNotify.showInstant(title: title, body: body);
            });
            _shownIds.add(id);
          }
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final m = docs[i].data() as Map<String, dynamic>;
            final title = m['title'] ?? 'Update';
            final body = m['body'] ?? '';
            final type = m['type'] ?? 'system';
            return ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: Icon(_iconFor(type)),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(body),
            );
          },
        );
      },
    );
  }

  // Use parent's _iconFor method
}

  IconData _iconFor(String type) {
    switch (type) {
      case 'approval': return Icons.check_circle_outline;
      case 'rejection': return Icons.block;
      case 'payment': return Icons.payment;
      case 'session': return Icons.video_call_outlined;
      case 'prescription': return Icons.description_outlined;
      default: return Icons.notifications_none;
    }
  }
  
