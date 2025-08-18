import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../constants/pbmc_theme.dart';

class SessionHistoryScreen extends StatelessWidget {
  const SessionHistoryScreen({super.key});

  static const String kAppointmentsColl   = 'appointments';
  static const String kSessionHistoryColl = 'session_history';

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in as doctor.')),
      );
    }

    // Main source: items that were migrated to history
    final historyQ = FirebaseFirestore.instance
        .collection(kSessionHistoryColl)
        .where('doctorId', isEqualTo: uid)
        .orderBy('migratedAt', descending: true);

    // Fallback: in case some sessions are still sitting in appointments
    final fallbackQ = FirebaseFirestore.instance
        .collection(kAppointmentsColl)
        .where('doctorId', isEqualTo: uid)
        .where('status', whereIn: ['completed', 'cancelled'])
        .orderBy('updatedAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session History', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
      ),
      body: PBMCTheme.buildBackground(
        child: StreamBuilder<QuerySnapshot>(
          stream: historyQ.snapshots(),
          builder: (_, histSnap) {
            if (histSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final historyDocs = histSnap.data?.docs ?? [];

            // If we already have items in history, show them.
            if (historyDocs.isNotEmpty) {
              return _HistoryList(docs: historyDocs);
            }

            // Otherwise, fall back to appointments with completed/cancelled.
            return StreamBuilder<QuerySnapshot>(
              stream: fallbackQ.snapshots(),
              builder: (_, fallSnap) {
                if (fallSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = fallSnap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('No past sessions.', style: TextStyle(color: Colors.white)),
                  );
                }
                return _HistoryList(docs: docs);
              },
            );
          },
        ),
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  final List<QueryDocumentSnapshot> docs;
  const _HistoryList({required this.docs});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final m = docs[i].data() as Map<String, dynamic>? ?? {};
        final patient = (m['motherName'] ?? 'Mother').toString();
        final slot    = (m['slotLabel'] ?? '').toString();
        final status  = (m['finalStatus'] ?? m['status'] ?? '').toString();
        final fee     = ((m['fee'] ?? 0) as num).toDouble();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(14),
          ),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(patient, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              status.isNotEmpty ? '$slot • $status' : slot,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text('Rs ${fee.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        );
      },
    );
  }
}
