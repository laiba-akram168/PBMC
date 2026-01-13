import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'dart:async';

class CaretakerApprovalStatusScreen extends StatefulWidget {
  const CaretakerApprovalStatusScreen({super.key});

  @override
  State<CaretakerApprovalStatusScreen> createState() =>
      _CaretakerApprovalStatusScreenState();
}

class _CaretakerApprovalStatusScreenState
    extends State<CaretakerApprovalStatusScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late Stream<DocumentSnapshot> _statusStream;
  late Timer _refreshTimer;

  @override
  void initState() {
    super.initState();
    _initializeStatusStream();

    // Auto-refresh every 10 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      setState(() {
        _initializeStatusStream();
      });
    });
  }

  void _initializeStatusStream() {
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      _statusStream = _firestore
          .collection('caretaker_registration')
          .doc(userId)
          .snapshots();
    }
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F9F4),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF2C4A3E),
        foregroundColor: Colors.white,
        title: Text(
          'Approval Status',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _statusStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF7CB8A5)),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red.shade300,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Unable to fetch status',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2C4A3E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 64,
                      color: Colors.orange.shade300,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Registration not found',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2C4A3E),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final isApproved = data['isApproved'] ?? false;
          final approvalStatus = data['approvalStatus'] ?? 'pending';
          final firstName = data['firstName'] ?? 'Caretaker';
          final rejectionReason = data['rejectionReason'];
          final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
          final approvalEmailSentAt =
              (data['approvalEmailSentAt'] as Timestamp?)?.toDate();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Status Card
                _buildStatusCard(
                  status: approvalStatus,
                  isApproved: isApproved,
                ),
                const SizedBox(height: 24),

                // Status Details
                _buildStatusDetails(
                  firstName: firstName,
                  approvalStatus: approvalStatus,
                  rejectionReason: rejectionReason,
                  createdAt: createdAt,
                  approvalEmailSentAt: approvalEmailSentAt,
                ),
                const SizedBox(height: 24),

                // Next Steps
                if (approvalStatus == 'pending')
                  _buildPendingSteps()
                else if (approvalStatus == 'approved')
                  _buildApprovedSteps()
                else if (approvalStatus == 'rejected')
                  _buildRejectedSteps(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusCard({required String status, required bool isApproved}) {
    Color backgroundColor;
    Color borderColor;
    Color textColor;
    IconData icon;
    String statusText;

    if (status == 'approved' || isApproved) {
      backgroundColor = const Color(0xFFE8F8F3);
      borderColor = const Color(0xFF7CB8A5);
      textColor = const Color(0xFF2C4A3E);
      icon = Icons.check_circle;
      statusText = 'Approved ✅';
    } else if (status == 'rejected') {
      backgroundColor = const Color(0xFFFEE8E8);
      borderColor = const Color(0xFFE53E3E);
      textColor = const Color(0xFFE53E3E);
      icon = Icons.cancel;
      statusText = 'Rejected ❌';
    } else {
      backgroundColor = const Color(0xFFFFF4E6);
      borderColor = const Color(0xFFF59E0B);
      textColor = const Color(0xFF92400E);
      icon = Icons.schedule;
      statusText = 'Pending ⏳';
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 64, color: borderColor),
          const SizedBox(height: 16),
          Text(
            statusText,
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _getStatusDescription(status),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: textColor.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusDescription(String status) {
    switch (status) {
      case 'approved':
        return 'Your registration has been approved! You can now login to your account.';
      case 'rejected':
        return 'Your registration was not approved. Please review the reason below.';
      default:
        return 'Your registration is under review. We will notify you once a decision is made.';
    }
  }

  Widget _buildStatusDetails({
    required String firstName,
    required String approvalStatus,
    required String? rejectionReason,
    required DateTime? createdAt,
    required DateTime? approvalEmailSentAt,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status Details',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2C4A3E),
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(label: 'Name', value: firstName),
            const Divider(height: 24),
            _buildDetailRow(
              label: 'Status',
              value: approvalStatus.toUpperCase(),
              valueColor: _getStatusColor(approvalStatus),
            ),
            const Divider(height: 24),
            if (createdAt != null)
              Column(
                children: [
                  _buildDetailRow(
                    label: 'Applied On',
                    value: _formatDate(createdAt),
                  ),
                  const Divider(height: 24),
                ],
              ),
            if (approvalEmailSentAt != null && approvalStatus == 'approved')
              Column(
                children: [
                  _buildDetailRow(
                    label: 'Approved On',
                    value: _formatDate(approvalEmailSentAt),
                  ),
                  const Divider(height: 24),
                ],
              ),
            if (rejectionReason != null && rejectionReason.isNotEmpty)
              _buildDetailRow(
                label: 'Rejection Reason',
                value: rejectionReason,
                isMultiLine: true,
                valueColor: Colors.red[700],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    Color? valueColor,
    bool isMultiLine = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor ?? const Color(0xFF2C4A3E),
            height: isMultiLine ? 1.5 : 1,
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green[600]!;
      case 'rejected':
        return Colors.red[600]!;
      default:
        return Colors.orange[600]!;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_getMonthName(date.month)} ${date.year}';
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  Widget _buildPendingSteps() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange[600], size: 24),
                const SizedBox(width: 12),
                Text(
                  'What happens next?',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2C4A3E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStep(
              number: 1,
              title: 'Review',
              description:
                  'Our team is reviewing your registration and documents.',
            ),
            const SizedBox(height: 12),
            _buildStep(
              number: 2,
              title: 'Verification',
              description:
                  'We verify your credentials and background information.',
            ),
            const SizedBox(height: 12),
            _buildStep(
              number: 3,
              title: 'Decision',
              description:
                  'You will receive an email with the approval decision.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule, color: Colors.blue[600], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Usually takes 1-3 business days',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.blue[900],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovedSteps() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.celebration, color: Colors.green[600], size: 24),
                const SizedBox(width: 12),
                Text(
                  'Welcome to PBMC!',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2C4A3E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStep(
              number: 1,
              title: 'Login',
              description:
                  'Use your email and password to login to your account.',
            ),
            const SizedBox(height: 12),
            _buildStep(
              number: 2,
              title: 'Complete Profile',
              description:
                  'Add more details about your services and experience.',
            ),
            const SizedBox(height: 12),
            _buildStep(
              number: 3,
              title: 'Start Accepting',
              description: 'Begin accepting care requests from mothers.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green[600], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'You can now login and start your journey with us!',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.green[900],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRejectedSteps() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.help_outline, color: Colors.red[600], size: 24),
                const SizedBox(width: 12),
                Text(
                  'What can you do?',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2C4A3E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStep(
              number: 1,
              title: 'Review Feedback',
              description:
                  'Read the rejection reason above carefully to understand the issue.',
            ),
            const SizedBox(height: 12),
            _buildStep(
              number: 2,
              title: 'Address Issues',
              description:
                  'Make the necessary improvements to meet our requirements.',
            ),
            const SizedBox(height: 12),
            _buildStep(
              number: 3,
              title: 'Reapply',
              description:
                  'Contact our support team to discuss reapplication options.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.mail, color: Colors.amber[800], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Contact support@pbmc.com for more information',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.amber[900],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep({
    required int number,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFF7CB8A5),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$number',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2C4A3E),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
