import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../constants/pbmc_theme.dart';

class PatientScreen extends StatelessWidget {
  const PatientScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in as doctor.', style: TextStyle(color: Colors.white)),
        ),
        backgroundColor: Colors.black, // fallback if PBMCTheme not applied here
      );
    }

    final q = FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: uid)
        .where('status', whereIn: ['scheduled', 'paid', 'completed', 'cancelled']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patients', style: TextStyle(color: Colors.white)),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: q.snapshots(),
            builder: (_, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                );
              }
              if (snap.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snap.error}',
                    style: const TextStyle(color: Colors.white),
                  ),
                );
              }
              final set = <String, Map<String, dynamic>>{};
              for (final d in (snap.data?.docs ?? [])) {
                final m = d.data() as Map<String, dynamic>;
                final mid = (m['motherId'] ?? '').toString();
                if (mid.isEmpty) continue;
                set[mid] = {
                  'motherId': mid,
                  'motherName': (m['motherName'] ?? 'Mother').toString(),
                };
              }
              final patients = set.values.toList()
                ..sort((a, b) => (a['motherName'] as String)
                    .toLowerCase()
                    .compareTo((b['motherName'] as String).toLowerCase()));

              if (patients.isEmpty) {
                return const Center(
                  child: Text('No patients yet.',
                      style: TextStyle(color: Colors.white)),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: patients.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = patients[i];
                  return Card(
                    elevation: 2,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(p['motherName'] ?? 'Mother'),
                      subtitle: Text(p['motherId'] ?? ''),
                      onTap: () {
                        // TODO: navigate to patient details if needed
                      },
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
}
