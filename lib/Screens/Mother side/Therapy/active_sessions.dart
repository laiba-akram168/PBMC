import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/session_visibility_service.dart';

class ActiveSessionsScreen extends StatelessWidget {
  const ActiveSessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        backgroundColor: PBMCTheme.scaffoldBackground,
        body: const Center(
          child: Text(
            'Please sign in to view active sessions',
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: PBMCTheme.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Active Sessions',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: false,
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('motherId', isEqualTo: uid)
                .where('status', whereIn: ['scheduled', 'paid', 'in_progress'])
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allDocs = snapshot.data?.docs ?? [];

              // ✅ Filter to show only active sessions (currently in progress)
              var docs = SessionVisibilityService.filterActiveSessions(allDocs);

              // ✅ Sort by start time
              docs = SessionVisibilityService.sortByStartTime(docs);

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              PBMCTheme.primaryColor.withOpacity(0.2),
                              PBMCTheme.primaryDark.withOpacity(0.1),
                            ],
                          ),
                        ),
                        child: Icon(
                          Icons.videocam_off_outlined,
                          size: 64,
                          color: PBMCTheme.primaryLight,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'No Active Sessions',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: PBMCTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You don\'t have any sessions in progress',
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final doctorName = data['doctorName'] ?? 'Doctor';
                  final method = data['method'] ?? 'video';
                  final slotLabel = data['slotLabel'] ?? '';

                  final startAt = (data['startAt'] as Timestamp?)?.toDate();
                  final endAt = (data['endAt'] as Timestamp?)?.toDate();

                  return _ActiveSessionCard(
                    doctorName: doctorName,
                    method: method,
                    slotLabel: slotLabel,
                    startTime: startAt,
                    endTime: endAt,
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

class _ActiveSessionCard extends StatelessWidget {
  final String doctorName;
  final String method;
  final String slotLabel;
  final DateTime? startTime;
  final DateTime? endTime;

  const _ActiveSessionCard({
    required this.doctorName,
    required this.method,
    required this.slotLabel,
    this.startTime,
    this.endTime,
  });

  @override
  Widget build(BuildContext context) {
    final timeRemaining = endTime != null
        ? SessionVisibilityService.getTimeRemaining(endTime!)
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            PBMCTheme.successColor.withOpacity(0.2),
            PBMCTheme.successColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PBMCTheme.successColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: PBMCTheme.successColor.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      PBMCTheme.successColor.withOpacity(0.3),
                      PBMCTheme.successColor.withOpacity(0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  method.toLowerCase().contains('video')
                      ? Icons.videocam
                      : Icons.call,
                  color: PBMCTheme.successColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: PBMCTheme.successColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.circle, size: 8, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'ACTIVE NOW',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      doctorName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: PBMCTheme.dividerColor.withOpacity(0.5)),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.schedule, size: 16, color: PBMCTheme.textSecondary),
              const SizedBox(width: 8),
              Text(
                slotLabel,
                style: TextStyle(
                  color: PBMCTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          if (timeRemaining != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.timer_outlined, size: 16, color: PBMCTheme.successColor),
                const SizedBox(width: 8),
                Text(
                  'Time remaining: ${SessionVisibilityService.formatTimeRemaining(timeRemaining)}',
                  style: TextStyle(
                    color: PBMCTheme.successColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // Join session logic
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.successColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.call, color: Colors.white),
              label: const Text(
                'Join Session',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
