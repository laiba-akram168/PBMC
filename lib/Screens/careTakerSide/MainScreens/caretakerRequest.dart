import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/services/feedback_service.dart';
import 'caretaker_feedback_form.dart';
import 'caretaker_chat_screen.dart';

class CaretakerRequestsScreen extends StatefulWidget {
  const CaretakerRequestsScreen({Key? key}) : super(key: key);

  @override
  State<CaretakerRequestsScreen> createState() =>
      _CaretakerRequestsScreenState();
}

class _CaretakerRequestsScreenState extends State<CaretakerRequestsScreen>
    with SingleTickerProviderStateMixin {
  final Color primaryColor = const Color(0xFF6F5792);
  final Color backgroundColor = const Color(0xFF452B53);
  final Color accentColor = const Color(0xFFA67DC8);
  final Color cardColor = Colors.white;
  final Color textColor = Colors.white;
  final Color headerColor = const Color(0xFF6F5792);

  // Local overrides so the card updates immediately when user accepts/rejects
  final Map<String, String> _localStatusOverrides = {};

  // Update caretaker_bookings to mirror job_requests decisions so the mother UI stays in sync
  Future<void> _updateCaretakerBookingsStatus({
    required String motherUid,
    required String caretakerUid,
    required String status,
    Timestamp? acceptedAt,
    Timestamp? cancelledAt,
    String? caretakerEmail,
  }) async {
    if (motherUid.isEmpty || caretakerUid.isEmpty) return;
    // Prefer to update the most recent pending booking for this pair
    final pendingQuery = await FirebaseFirestore.instance
        .collection('caretaker_bookings')
        .where('motherUid', isEqualTo: motherUid)
        .where('caretakerUid', isEqualTo: caretakerUid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get();

    if (pendingQuery.docs.isNotEmpty) {
      final doc = pendingQuery.docs.first;
      await doc.reference.update({
        'status': status,
        if (acceptedAt != null) 'acceptedAt': acceptedAt,
        if (cancelledAt != null) 'cancelledAt': cancelledAt,
      });
      return;
    }

    // Fallback: update any recent booking for this pair (in case status already changed)
    final anyRecent = await FirebaseFirestore.instance
        .collection('caretaker_bookings')
        .where('motherUid', isEqualTo: motherUid)
        .where('caretakerUid', isEqualTo: caretakerUid)
        .orderBy('createdAt', descending: true)
        .limit(3)
        .get();
    for (final doc in anyRecent.docs) {
      await doc.reference.update({
        'status': status,
        if (acceptedAt != null) 'acceptedAt': acceptedAt,
        if (cancelledAt != null) 'cancelledAt': cancelledAt,
      });
    }

    // Second fallback: legacy bookings missing caretakerUid, match by caretakerEmail
    if ((caretakerEmail ?? '').isNotEmpty) {
      final emailQuery = await FirebaseFirestore.instance
          .collection('caretaker_bookings')
          .where('motherUid', isEqualTo: motherUid)
          .where('caretakerEmail', isEqualTo: caretakerEmail)
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (emailQuery.docs.isNotEmpty) {
        final doc = emailQuery.docs.first;
        await doc.reference.update({
          'status': status,
          if (acceptedAt != null) 'acceptedAt': acceptedAt,
          if (cancelledAt != null) 'cancelledAt': cancelledAt,
        });
      }
    }
  }

  // Tab controller for filtering
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scaleFactor = screenWidth / 375; // base width for scaling
    final caretakerEmail = FirebaseAuth.instance.currentUser?.email ?? '';
    //print('Current Caretaker Email: ' + caretakerEmail);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          'Job Requests',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18 * scaleFactor,
          ),
        ),
        backgroundColor: headerColor,
        centerTitle: true,
        elevation: 4,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      body: Column(
        children: [
          // Tab Bar
          Container(
            color: headerColor,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14 * scaleFactor,
              ),
              unselectedLabelStyle: TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: 14 * scaleFactor,
              ),
              tabs: [
                Tab(text: 'Pending'),
                Tab(text: 'Accepted'),
                Tab(text: 'Rejected'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFilteredJobRequestsList(
                  caretakerEmail,
                  'pending',
                  scaleFactor,
                ),
                _buildFilteredJobRequestsList(
                  caretakerEmail,
                  'accepted',
                  scaleFactor,
                ),
                _buildFilteredJobRequestsList(
                  caretakerEmail,
                  'rejected',
                  scaleFactor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilteredJobRequestsList(
    String caretakerEmail,
    String status,
    double scaleFactor,
  ) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('job_requests')
          .where('caretakerEmail', isEqualTo: caretakerEmail)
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

        // Filter by status at UI level
        final filteredDocs = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>?;
          final docStatus = data?['status'] ?? 'pending';
          return docStatus == status;
        }).toList();

        if (filteredDocs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  status == 'accepted'
                      ? Icons.check_circle_outline
                      : status == 'rejected'
                      ? Icons.cancel_outlined
                      : Icons.pending_outlined,
                  size: 64 * scaleFactor,
                  color: Colors.white54,
                ),
                SizedBox(height: 16 * scaleFactor),
                Text(
                  'No ${status} requests found',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16 * scaleFactor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: EdgeInsets.symmetric(vertical: 8 * scaleFactor),
          itemCount: filteredDocs.length,
          itemBuilder: (context, index) {
            final data = filteredDocs[index].data() as Map<String, dynamic>?;
            final docRef = filteredDocs[index].reference;
            final docId = filteredDocs[index].id;
            final motherName = data?['motherName'] ?? 'Unknown';
            final location = data?['address'] ?? '-';
            final fromTime = data?['fromTime'] ?? '-';
            final toTime = data?['toTime'] ?? '-';
            // price removed from card display; keep raw data if needed later
            final requestStatus = data?['status'] ?? 'pending';
            // Apply optimistic override if present
            final effectiveStatus =
                _localStatusOverrides[docId] ?? requestStatus;
            final services = (data?['services'] as List?)?.join(', ') ?? '-';
            final description = data?['description'] ?? '-';
            final createdAt = data?['createdAt'] is Timestamp
                ? (data?['createdAt'] as Timestamp).toDate()
                : null;
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 15 * scaleFactor,
                vertical: 10 * scaleFactor,
              ),
              child: Card(
                color: cardColor,
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16 * scaleFactor),
                ),
                child: Padding(
                  padding: EdgeInsets.all(16 * scaleFactor),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: avatar + name + timestamp
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 20 * scaleFactor,
                            backgroundColor: primaryColor.withOpacity(0.12),
                            child: Icon(
                              Icons.person,
                              color: primaryColor,
                              size: 22 * scaleFactor,
                            ),
                          ),
                          SizedBox(width: 12 * scaleFactor),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  motherName,
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16 * scaleFactor,
                                  ),
                                ),
                                if (createdAt != null)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: 4 * scaleFactor,
                                    ),
                                    child: Text(
                                      '${createdAt.toLocal().toString().substring(0, 16)}',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12 * scaleFactor,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // status chip
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10 * scaleFactor,
                              vertical: 6 * scaleFactor,
                            ),
                            decoration: BoxDecoration(
                              color: effectiveStatus == 'accepted'
                                  ? Colors.green.withOpacity(0.12)
                                  : effectiveStatus == 'rejected'
                                  ? Colors.red.withOpacity(0.06)
                                  : Colors.grey.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(
                                20 * scaleFactor,
                              ),
                            ),
                            child: Text(
                              effectiveStatus[0].toUpperCase() +
                                  effectiveStatus.substring(1),
                              style: TextStyle(
                                color: effectiveStatus == 'accepted'
                                    ? Colors.green
                                    : effectiveStatus == 'rejected'
                                    ? Colors.red
                                    : Colors.black54,
                                fontWeight: FontWeight.w600,
                                fontSize: 12 * scaleFactor,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 12 * scaleFactor),

                      // Location & Time as chips
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  Icons.location_on,
                                  color: accentColor,
                                  size: 16 * scaleFactor,
                                ),
                                SizedBox(width: 6 * scaleFactor),
                                Expanded(
                                  child: Text(
                                    location,
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontSize: 13 * scaleFactor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12 * scaleFactor),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                color: accentColor,
                                size: 16 * scaleFactor,
                              ),
                              SizedBox(width: 6 * scaleFactor),
                              Text(
                                '$fromTime - $toTime',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 13 * scaleFactor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Services as wrap of chips
                      if (services != '-' && services.isNotEmpty) ...[
                        SizedBox(height: 10 * scaleFactor),
                        Wrap(
                          spacing: 8 * scaleFactor,
                          runSpacing: 6 * scaleFactor,
                          children: (services.split(',')).map((s) {
                            final label = s.trim();
                            if (label.isEmpty) return const SizedBox();
                            return Chip(
                              label: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 12 * scaleFactor,
                                  color: Colors.black87,
                                ),
                              ),
                              backgroundColor: Colors.grey[100],
                            );
                          }).toList(),
                        ),
                      ],

                      // Description
                      if (description != '-' && description.isNotEmpty) ...[
                        SizedBox(height: 10 * scaleFactor),
                        Text(
                          description,
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 13 * scaleFactor,
                          ),
                        ),
                      ],

                      SizedBox(height: 12 * scaleFactor),

                      // Actions or status
                      if (effectiveStatus == 'pending')
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  'Accept',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14 * scaleFactor,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      10 * scaleFactor,
                                    ),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    vertical: 12 * scaleFactor,
                                  ),
                                ),
                                onPressed: () async {
                                  // optimistic update
                                  setState(
                                    () => _localStatusOverrides[docId] =
                                        'accepted',
                                  );
                                  try {
                                    final now = FieldValue.serverTimestamp();
                                    await docRef.update({
                                      'status': 'accepted',
                                      'acceptedAt': now,
                                    });
                                    final motherUid = data?['motherUid'] ?? '';
                                    final caretakerUid =
                                        data?['caretakerUid'] ?? '';
                                    final caretakerEmail =
                                        data?['caretakerEmail'] ?? '';
                                    final motherName =
                                        data?['motherName'] ?? '';
                                    final caretakerName = '';
                                    // Stable chat id based on the two UIDs
                                    String chatId =
                                        motherUid.compareTo(caretakerUid) < 0
                                        ? '${motherUid}_${caretakerUid}'
                                        : '${caretakerUid}_${motherUid}';
                                    final chatDoc = FirebaseFirestore.instance
                                        .collection('chats')
                                        .doc(chatId);
                                    final chatSnapshot = await chatDoc.get();
                                    if (!chatSnapshot.exists) {
                                      await chatDoc.set({
                                        'motherUid': motherUid,
                                        'caretakerUid': caretakerUid,
                                        'participants': [
                                          motherUid,
                                          caretakerUid,
                                        ],
                                        'createdAt':
                                            FieldValue.serverTimestamp(),
                                        'lastMessage': '',
                                        'lastTimestamp':
                                            FieldValue.serverTimestamp(),
                                        'enabled': true,
                                        'motherName': motherName,
                                        'caretakerName': caretakerName,
                                      });
                                    } else {
                                      await chatDoc.set({
                                        'enabled': true,
                                      }, SetOptions(merge: true));
                                    }

                                    // Keep caretaker_bookings in sync so mothers see the update
                                    await _updateCaretakerBookingsStatus(
                                      motherUid: motherUid,
                                      caretakerUid: caretakerUid,
                                      status: 'accepted',
                                      acceptedAt: Timestamp.now(),
                                      caretakerEmail: caretakerEmail,
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Chat enabled!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  } catch (e) {
                                    // rollback on failure
                                    setState(
                                      () => _localStatusOverrides.remove(docId),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Failed to accept: ${e.toString()}',
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                            SizedBox(width: 12 * scaleFactor),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                                label: Text(
                                  'Decline',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14 * scaleFactor,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      10 * scaleFactor,
                                    ),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    vertical: 12 * scaleFactor,
                                  ),
                                ),
                                onPressed: () async {
                                  setState(
                                    () => _localStatusOverrides[docId] =
                                        'rejected',
                                  );
                                  try {
                                    final now = FieldValue.serverTimestamp();
                                    await docRef.update({
                                      'status': 'rejected',
                                      'cancelledAt': now,
                                    });
                                    await _updateCaretakerBookingsStatus(
                                      motherUid: data?['motherUid'] ?? '',
                                      caretakerUid: data?['caretakerUid'] ?? '',
                                      status: 'rejected',
                                      cancelledAt: Timestamp.now(),
                                      caretakerEmail:
                                          data?['caretakerEmail'] ?? '',
                                    );
                                  } catch (e) {
                                    setState(
                                      () => _localStatusOverrides.remove(docId),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Failed to decline: ${e.toString()}',
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        )
                      else if (effectiveStatus == 'accepted')
                        Row(
                          children: [
                            Expanded(
                              child: _buildChatButton(
                                context,
                                docId,
                                data!,
                                scaleFactor,
                              ),
                            ),
                            SizedBox(width: 8 * scaleFactor),
                            Expanded(
                              child: _buildFeedbackButton(
                                context,
                                docId,
                                data!,
                                scaleFactor,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFeedbackButton(
    BuildContext context,
    String jobRequestId,
    Map<String, dynamic> jobData,
    double scaleFactor,
  ) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const SizedBox.shrink();

    return FutureBuilder<bool>(
      future: _checkIfFeedbackExists(jobRequestId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 40 * scaleFactor,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final feedbackExists = snapshot.data ?? false;
        final motherUid = jobData['motherUid'] ?? '';
        final motherName = jobData['motherName'] ?? 'Mother';

        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CaretakerFeedbackFormScreen(
                    jobRequestId: jobRequestId,
                    motherUid: motherUid,
                    motherName: motherName,
                    jobRequestData: jobData,
                  ),
                ),
              );
            },
            icon: Icon(
              feedbackExists ? Icons.edit : Icons.star,
              color: Colors.white,
              size: 18 * scaleFactor,
            ),
            label: Text(
              feedbackExists ? 'View/Edit Feedback' : 'Rate Mother',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14 * scaleFactor,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6F5792),
              padding: EdgeInsets.symmetric(vertical: 12 * scaleFactor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10 * scaleFactor),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChatButton(
    BuildContext context,
    String jobRequestId,
    Map<String, dynamic> jobData,
    double scaleFactor,
  ) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const SizedBox.shrink();

    final motherUid = jobData['motherUid'] ?? '';

    // Generate chat ID (same logic as mother side)
    String chatId = '';
    if (motherUid.isNotEmpty && currentUser.uid.isNotEmpty) {
      chatId = motherUid.compareTo(currentUser.uid) < 0
          ? '${motherUid}_${currentUser.uid}'
          : '${currentUser.uid}_$motherUid';
    }

    if (chatId.isEmpty || motherUid.isEmpty) {
      return const SizedBox.shrink();
    }

    return ElevatedButton.icon(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                CaretakerChatScreen(chatId: chatId, motherUid: motherUid),
          ),
        );
      },
      icon: Icon(Icons.chat, color: Colors.white, size: 18 * scaleFactor),
      label: Text(
        'Chat',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 14 * scaleFactor,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF4BA869),
        padding: EdgeInsets.symmetric(vertical: 12 * scaleFactor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10 * scaleFactor),
        ),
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
        feedbackType: 'caretaker_to_mother',
      );
      return existing != null;
    } catch (e) {
      print('Error checking feedback: $e');
      return false;
    }
  }
}
