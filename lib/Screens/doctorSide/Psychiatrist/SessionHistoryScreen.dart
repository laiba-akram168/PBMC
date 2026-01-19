import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../../constants/pbmc_theme.dart';

class SessionHistoryScreen extends StatelessWidget {
  const SessionHistoryScreen({Key? key}) : super(key: key);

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

    // Primary history query (migrated items) – no orderBy to avoid index requirement.
    final historyQ = FirebaseFirestore.instance
        .collection(kSessionHistoryColl)
        .where('doctorId', isEqualTo: uid);

    // Fallback: finished appointments that weren’t migrated (yet)
    final fallbackQ = FirebaseFirestore.instance
        .collection(kAppointmentsColl)
        .where('doctorId', isEqualTo: uid)
        .where('status', whereIn: ['completed', 'cancelled']);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session History', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: StreamBuilder<QuerySnapshot>(
          stream: historyQ.snapshots(),
          builder: (_, histSnap) {
            if (histSnap.hasError) {
              return _ErrorView(
                message: 'Could not load session history.\n${histSnap.error}',
                hint:
                'If you see an index error, open the link in your debug console to create it.\nAlso verify that archived docs include doctorId and migratedAt.',
              );
            }

            if (histSnap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(PBMCTheme.motherPrimary),
                ),
              );
            }

            final historyDocs = histSnap.data?.docs ?? [];

            if (historyDocs.isNotEmpty) {
              return _HistoryList(docs: historyDocs, fromHistory: true, sessionHistoryColl: kSessionHistoryColl);
            }

            // No migrated items → check appointments fallback
            return StreamBuilder<QuerySnapshot>(
              stream: fallbackQ.snapshots(),
              builder: (_, fallSnap) {
                if (fallSnap.hasError) {
                  return _ErrorView(
                    message: 'Could not load completed appointments.\n${fallSnap.error}',
                    hint: 'Check Firestore indexes and security rules.',
                  );
                }
                if (fallSnap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation(PBMCTheme.motherPrimary),
                    ),
                  );
                }
                final docs = fallSnap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history, size: 64, color: Colors.white70),
                        SizedBox(height: 16),
                        Text('No Past Sessions',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                        SizedBox(height: 8),
                        Text('Your completed sessions will appear here',
                            style: TextStyle(color: Colors.white70, fontSize: 14), textAlign: TextAlign.center),
                      ],
                    ),
                  );
                }
                return _HistoryList(docs: docs, fromHistory: false, sessionHistoryColl: kSessionHistoryColl);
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
  final bool fromHistory;
  final String sessionHistoryColl;
  const _HistoryList({required this.docs, required this.fromHistory, required this.sessionHistoryColl});

  @override
  Widget build(BuildContext context) {
    // Client-side sort (desc) by best timestamp available.
    final sorted = List.of(docs)..sort((a, b) {
      final am = a.data() as Map<String, dynamic>? ?? {};
      final bm = b.data() as Map<String, dynamic>? ?? {};
      final ta = _bestTs(am);
      final tb = _bestTs(bm);
      return tb.compareTo(ta);
    });

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final m = sorted[i].data() as Map<String, dynamic>? ?? {};

        // Names
        final doctor = (m['doctorName'] ?? 'Doctor').toString();
        final patient = (m['motherName'] ?? 'Mother').toString();

        // Other fields
        final slot    = (m['slotLabel'] ?? '').toString();
        final status  = (m['finalStatus'] ?? m['status'] ?? '').toString();
        final fee     = ((m['fee'] ?? 0) as num).toDouble();

        // Date
        final date = _getSessionDate(m);
        final dateText = date != null ? DateFormat('MMM dd, yyyy').format(date) : '';

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha((255 * 0.08).toInt()), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    // Leading avatar with doctor initials
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: PBMCTheme.motherPrimary.withAlpha((255 * 0.12).toInt()),
                      child: Text(_initials(doctor),
                          style: TextStyle(color: PBMCTheme.motherPrimary, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 12),

                    // Texts
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Headline: Dr. {doctor} → {patient}
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Dr. $doctor',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.arrow_forward, size: 16, color: Colors.grey.shade600),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  patient,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87),
                                ),
                              ),
                            ],
                          ),

                          // Slot line
                          if (slot.isNotEmpty)
                            Text(slot, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                          const SizedBox(height: 6),

                          // Status chip + date
                          Row(
                            children: [
                              _StatusChip(text: status),
                              if (dateText.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Text(dateText, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Right column: fee + Completed label if from history
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Rs ${fee.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.black87)),
                        if (fromHistory)
                          const Padding(
                            padding: EdgeInsets.only(top: 4.0),
                            child: Text('Completed',
                                style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                  ],
                ),

                // Add actions for incomplete sessions
                if (status.toLowerCase() != 'completed')
                  Row(
                    children: [
                      // Mark as Completed button (existing code)
                      // ...existing code for Mark as Completed...
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          // Show dialog for file picker and notes
                          final result = await FilePicker.platform.pickFiles(type: FileType.any);
                          if (result == null || result.files.isEmpty) return;
                          final file = result.files.first;
                          final notesController = TextEditingController();
                          await showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Upload Prescription & Notes'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Selected file: ${file.name}'),
                                  TextField(
                                    controller: notesController,
                                    decoration: const InputDecoration(labelText: 'Session Notes'),
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    Navigator.pop(ctx);
                                    // Upload file to Firebase Storage
                                    final storageRef = FirebaseStorage.instance.ref().child('prescriptions/${sorted[i].id}/${file.name}');
                                    final uploadTask = storageRef.putData(file.bytes!);
                                    final snapshot = await uploadTask;
                                    final url = await snapshot.ref.getDownloadURL();
                                    // Update Firestore document
                                    await FirebaseFirestore.instance.collection(sessionHistoryColl)
                                      .doc(sorted[i].id)
                                      .update({
                                        'prescriptionUrl': url,
                                        'notes': notesController.text,
                                      });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Prescription and notes uploaded!')),
                                    );
                                  },
                                  child: const Text('Upload'),
                                ),
                              ],
                            ),
                          );
                        },
                        child: const Text('Upload Prescription'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static DateTime _bestTs(Map<String, dynamic> m) =>
      (m['migratedAt'] as Timestamp?)?.toDate() ??
      (m['endedAt'] as Timestamp?)?.toDate() ??
      (m['updatedAt'] as Timestamp?)?.toDate() ??
      (m['createdAt'] as Timestamp?)?.toDate() ??
      DateTime.fromMillisecondsSinceEpoch(0);

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\\s+'));
    if (parts.isEmpty) return 'D';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  DateTime? _getSessionDate(Map<String, dynamic> data) {
    final migratedAt = data['migratedAt'] as Timestamp?;
    final updatedAt  = data['updatedAt']  as Timestamp?;
    final createdAt  = data['createdAt']  as Timestamp?;
    final sessionDt  = data['sessionDate'] as Timestamp?;
    return migratedAt?.toDate() ?? updatedAt?.toDate() ?? sessionDt?.toDate() ?? createdAt?.toDate();
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  const _StatusChip({required this.text});

  Color _color(String s) {
    switch (s.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _color(text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: c.withAlpha((255 * 0.12).toInt()), borderRadius: BorderRadius.circular(8)),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.3),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final String? hint;
  const _ErrorView({required this.message, this.hint});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: PBMCTheme.errorColor, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
            if (hint != null) ...[
              const SizedBox(height: 12),
              Text(hint!, style: const TextStyle(color: Colors.white70, fontSize: 14), textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
