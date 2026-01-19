import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final stream = FirebaseFirestore.instance
        .collection('notifications')
        .where('toUser', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.motherPrimary, centerTitle: true,
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (_, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = s.data?.docs ?? [];
            if (docs.isEmpty) return const Center(child: Text('No notifications'));

            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final d = docs[i];
                final n = d.data();
                final title = (n['title'] ?? 'Notification').toString();
                final body = (n['body'] ?? '').toString();
                final createdAt = (n['createdAt'] as Timestamp?)?.toDate();
                final read = (n['read'] ?? false) == true;

                return Dismissible(
                  key: ValueKey(d.id),
                  background: Container(color: PBMCTheme.motherPrimary.withOpacity(0.6)),
                  onDismissed: (_) => d.reference.delete(),
                  child: Card(
                    child: ListTile(
                      title: Text(
                        title,
                        style: TextStyle(fontWeight: read ? FontWeight.normal : FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (body.isNotEmpty) Text(body),
                          if (createdAt != null)
                            Text(DateFormat('MMM d, hh:mm a').format(createdAt),
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                      trailing: IconButton(
                        icon: Icon(read ? Icons.mark_email_read : Icons.mark_email_unread),
                        onPressed: () => d.reference.update({'read': true}),
                        tooltip: 'Mark as read',
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
