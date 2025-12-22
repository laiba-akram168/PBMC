import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/Screens/Mother%20side/Mother/mother_feedback_form.dart';
import 'package:pbmc/services/feedback_service.dart';

import '../caretaker/mother_caretaker_chat_screen.dart';

class MotherHistoryScreen extends StatelessWidget {
  const MotherHistoryScreen({Key? key}) : super(key: key);

  // Helper: try to resolve caretaker name from registration collection by uid or email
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
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final motherUid = user?.uid;

    // Agar user null ho (not logged in), simple screen dikhado
    if (motherUid == null || motherUid.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'My Job Requests History',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF6F5792),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF452B53),
        body: const Center(
          child: Text(
            'Please sign in to view your history.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Caretaker History',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF6F5792),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: const Color(0xFF452B53),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('job_requests')
            .where('motherUid', isEqualTo: motherUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Error loading history',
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

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final address = (data['address'] ?? '-').toString();
              final fromTime = (data['fromTime'] ?? '-').toString();
              final toTime = (data['toTime'] ?? '-').toString();
              final rawStatus = (data['status'] ?? 'pending').toString();
              final caretEmail = (data['caretakerEmail'] ?? '').toString();
              final caretUid = (data['caretakerUid'] ?? '').toString();

              String prettyStatus;
              if (rawStatus.isEmpty) {
                prettyStatus = 'Pending';
              } else {
                prettyStatus =
                    rawStatus[0].toUpperCase() + rawStatus.substring(1);
              }

              Color statusColor;
              switch (rawStatus.toLowerCase()) {
                case 'accepted':
                  statusColor = Colors.green;
                  break;
                case 'rejected':
                  statusColor = Colors.red;
                  break;
                default:
                  statusColor = Colors.orange;
              }

              return Card(
                color: Colors.white,
                elevation: 6,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF4BA869).withOpacity(0.12),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Color(0xFF4BA869),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: (() {
                              // if caretakerName present in job_requests use it, otherwise resolve via FutureBuilder
                              final rawName = (data['caretakerName'] ?? '')
                                  .toString();
                              if (rawName.isNotEmpty && rawName != '-') {
                                return Text(
                                  rawName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                    color: Color(0xFF4BA869),
                                  ),
                                );
                              }
                              return FutureBuilder<String>(
                                future: _resolveCaretakerName(
                                  caretUid,
                                  caretEmail,
                                ),
                                builder: (context, snapName) {
                                  final name = snapName.data ?? '-';
                                  if (snapName.connectionState ==
                                      ConnectionState.waiting) {
                                    return Row(
                                      children: [
                                        SizedBox(width: 8),
                                        SizedBox(
                                          height: 14,
                                          width: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Loading...',
                                          style: const TextStyle(
                                            color: Color(0xFF4BA869),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                  return Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17,
                                      color: Color(0xFF4BA869),
                                    ),
                                  );
                                },
                              );
                            })(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Color(0xFF6F5792),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              address,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            color: Color(0xFF6F5792),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$fromTime - $toTime',
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            'Status: ',
                            style: const TextStyle(
                              color: Color(0xFF452B53),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            prettyStatus,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),

                      // Chat and Feedback Buttons (only for accepted jobs)
                      if (rawStatus.toLowerCase() == 'accepted') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildChatButton(
                                context,
                                caretUid,
                                caretEmail,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildFeedbackButton(
                                context,
                                docs[index].id,
                                data,
                                caretUid,
                                caretEmail,
                              ),
                            ),
                          ],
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

  Widget _buildChatButton(
    BuildContext context,
    String caretakerUid,
    String caretakerEmail,
  ) {
    return ElevatedButton.icon(
      onPressed: () async {
        // Resolve caretaker name
        String caretakerName = await _resolveCaretakerName(
          caretakerUid,
          caretakerEmail,
        );

        if (caretakerUid.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Caretaker information not available'),
            ),
          );
          return;
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MotherCaretakerChatScreen(
              caretakerUid: caretakerUid,
              caretakerName: caretakerName,
              caretakerProfileUrl: '',
            ),
          ),
        );
      },
      icon: const Icon(Icons.chat, color: Colors.white, size: 18),
      label: const Text(
        'Chat',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF4BA869),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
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
