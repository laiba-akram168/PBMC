import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../constants/pbmc_theme.dart';

class EarningScreen extends StatelessWidget {
  const EarningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Please sign in as doctor.'));

    final q = FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .where('status', whereIn: ['paid', 'scheduled', 'completed']);

    return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Earnings',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: PBMCTheme.cardColor,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: PBMCTheme.buildBackground(
      child: StreamBuilder<QuerySnapshot>(
        stream: q.snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;

          double total = 0;
          for (final d in docs) {
            final m = d.data() as Map<String, dynamic>;
            total += ((m['fee'] ?? 0) as num).toDouble();
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Total Earnings', style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16)),
              const SizedBox(height: 8),
              Text('Rs ${total.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final m = docs[i].data() as Map<String, dynamic>;
                    final patient = (m['motherName'] ?? 'Mother').toString();
                    final slot    = (m['slotLabel'] ?? '').toString();
                    final fee     = ((m['fee'] ?? 0) as num).toDouble();
                    final status  = (m['status'] ?? '').toString();
                    return Container(
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.2))),
                      child: ListTile(
                        title: Text(patient, style: const TextStyle(color: Colors.white)),
                        subtitle: Text('$slot • $status', style: const TextStyle(color: Colors.white70)),
                        trailing: Text('Rs ${fee.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                    );
                  },
                ),
              ),
            ]),
          );
        },
      ),
    )
    );
  }
}
