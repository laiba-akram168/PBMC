import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/Screens/Mother%20side/Mother/mother_feedback_form.dart';
import 'package:pbmc/services/feedback_service.dart';
import '../../../constants/pbmc_theme.dart';

class MotherJobRequestsScreen extends StatelessWidget {
  const MotherJobRequestsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final motherUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Job Requests',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.secondaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: PBMCTheme.cardColor,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('job_requests')
            .where('motherUid', isEqualTo: motherUid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Error loading requests',
                style: TextStyle(color: Colors.white),
              ),
            );
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No job requests found.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(color: Colors.white24),
            itemBuilder: (context, i) {
              final data = docs[i].data() as Map<String, dynamic>?;
              final caretakerUid = data?['caretakerUid'] ?? '-';
              final address = data?['address'] ?? '-';
              final fromTime = data?['fromTime'] ?? '-';
              final toTime = data?['toTime'] ?? '-';
              final description = data?['description'] ?? '-';
              final services = (data?['services'] as List?)?.join(', ') ?? '-';
              final status = data?['status'] ?? 'pending';
              final caretakerEmail = data?['caretakerEmail'] ?? '';
              final caretakerName = data?['caretakerName'] ?? '';
              final docId = docs[i].id;

              return Card(
                color: Colors.white10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              caretakerName.isNotEmpty
                                  ? caretakerName
                                  : 'Caretaker: ${caretakerUid.toString().substring(0, caretakerUid.toString().length > 8 ? 8 : caretakerUid.toString().length)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: status == 'pending'
                                  ? Colors.orange
                                  : status == 'accepted'
                                  ? Colors.green
                                  : Colors.red,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status.toString().toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.location_on, 'Address: $address'),
                      const SizedBox(height: 4),
                      _buildInfoRow(
                        Icons.access_time,
                        'Time: $fromTime - $toTime',
                      ),
                      const SizedBox(height: 4),
                      if (description != '-')
                        _buildInfoRow(
                          Icons.description,
                          'Description: $description',
                        ),
                      if (services != '-') ...[
                        const SizedBox(height: 4),
                        _buildInfoRow(Icons.work, 'Services: $services'),
                      ],
                      // Feedback Button (only for accepted jobs)
                      if (status.toString().toLowerCase() == 'accepted') ...[
                        const SizedBox(height: 12),
                        _buildFeedbackButton(
                          context,
                          docId,
                          data ?? {},
                          caretakerUid.toString(),
                          caretakerEmail.toString(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackButton(
    BuildContext context,
    String jobRequestId,
    Map<String, dynamic> jobData,
    String caretakerUid,
    String caretakerEmail,
  ) {
    return FutureBuilder<bool>(
      future: _checkIfFeedbackExists(jobRequestId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 40,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final feedbackExists = snapshot.data ?? false;

        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              // Resolve caretaker name
              String caretakerName = await _resolveCaretakerName(
                caretakerUid,
                caretakerEmail,
              );

              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MotherFeedbackFormScreen(
                    jobRequestId: jobRequestId,
                    caretakerUid: caretakerUid.isEmpty ? '' : caretakerUid,
                    caretakerName: caretakerName,
                    jobRequestData: jobData,
                  ),
                ),
              );
            },
            icon: Icon(
              feedbackExists ? Icons.edit : Icons.star,
              color: Colors.white,
            ),
            label: Text(
              feedbackExists ? 'View/Edit Feedback' : 'Give Feedback',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6F5792),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<String> _resolveCaretakerName(String? uid, String? email) async {
    try {
      final firestore = FirebaseFirestore.instance;
      if (uid != null && uid.isNotEmpty) {
        final doc = await firestore
            .collection('caretaker_registration')
            .doc(uid)
            .get();
        if (doc.exists) {
          final data = doc.data();
          final first = (data?['firstName'] ?? '').toString();
          final last = (data?['lastName'] ?? '').toString();
          final full = (first + ' ' + last).trim();
          if (full.isNotEmpty) return full;
        }
      }
      if (email != null && email.isNotEmpty) {
        final q = await firestore
            .collection('caretaker_registration')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (q.docs.isNotEmpty) {
          final data = q.docs.first.data();
          final first = (data['firstName'] ?? '').toString();
          final last = (data['lastName'] ?? '').toString();
          final full = (first + ' ' + last).trim();
          if (full.isNotEmpty) return full;
        }
      }
    } catch (_) {}
    return 'Caretaker';
  }

  Future<bool> _checkIfFeedbackExists(String jobRequestId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return false;

    try {
      final feedbackService = FeedbackService();
      final existing = await feedbackService.getExistingFeedback(
        jobRequestId: jobRequestId,
        fromUid: currentUser.uid,
        feedbackType: 'mother_to_caretaker',
      );
      return existing != null;
    } catch (e) {
      print('Error checking feedback: $e');
      return false;
    }
  }
}
