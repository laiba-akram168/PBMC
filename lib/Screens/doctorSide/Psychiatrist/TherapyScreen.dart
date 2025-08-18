import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../constants/pbmc_theme.dart';

class TherapyScreen extends StatelessWidget {
  const TherapyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in as doctor.')),
      );
    }

    final q = FirebaseFirestore.instance
        .collection('therapy_requests')
        .where('doctorId', isEqualTo: uid)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Therapy Requests',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.cardColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: PBMCTheme.buildBackground(
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: q.snapshots(),
            builder: (_, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No requests yet.',
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final m = docs[i].data() as Map<String, dynamic>;
                  final requestId = (m['id'] ?? docs[i].id).toString();
                  final motherId = (m['motherId'] ?? '').toString();
                  final patient = (m['motherName'] ?? 'Mother').toString();
                  final slot = (m['slotLabel'] ?? '').toString();
                  final method = (m['method'] ?? 'video').toString();
                  final fee = ((m['fee'] ?? 0) as num).toDouble();
                  final status = (m['status'] ?? 'pending').toString();
                  final msg = (m['message'] ?? '').toString();

                  return Card(
                    elevation: 3,
                    color: Colors.white.withOpacity(0.10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: PBMCTheme.primaryColor.withOpacity(0.25),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      title: Text(
                        patient,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Slot: $slot • $method • Rs ${fee.toStringAsFixed(0)}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            if (msg.isNotEmpty)
                              Text(
                                'Note: $msg',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            Text(
                              'Status: $status',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      trailing: (status == 'pending')
                          ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Reject',
                            onPressed: () async {
                              await _setStatus(requestId, 'rejected');
                              await _notify(
                                motherId,
                                'Request Rejected',
                                'Your therapy request was rejected.',
                              );
                            },
                            icon: const Icon(Icons.close,
                                color: Colors.redAccent),
                          ),
                          IconButton(
                            tooltip: 'Accept',
                            onPressed: () async {
                              await _setStatus(requestId, 'accepted');
                              await _notify(
                                motherId,
                                'Request Accepted',
                                'Doctor accepted your request. Please pay to confirm.',
                              );
                            },
                            icon: const Icon(Icons.check,
                                color: Colors.greenAccent),
                          ),
                        ],
                      )
                          : null,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _setStatus(String requestId, String status) async {
    await FirebaseFirestore.instance
        .collection('therapy_requests')
        .doc(requestId)
        .update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _notify(String motherId, String title, String body) async {
    await FirebaseFirestore.instance.collection('notifications').add({
      'toUser': motherId,
      'title': title,
      'body': body,
      'createdAt': FieldValue.serverTimestamp(),
      'read': false,
    });
  }
}
