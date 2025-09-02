import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/Screens/Mother%20side/Therapy/Request_List.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/core/local_notify.dart';

class RequestStatusScreen extends StatefulWidget {
  final String requestId;
  const RequestStatusScreen({super.key, required this.requestId});

  @override
  State<RequestStatusScreen> createState() => _RequestStatusScreenState();
}

class _RequestStatusScreenState extends State<RequestStatusScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  String? _lastStatus;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('therapy_requests').doc(widget.requestId);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Request Status',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => MyRequestsScreen()),
              );
            }

        ),
      ),
      body: PBMCTheme.buildBackground(
        child: SafeArea(
          child: StreamBuilder<DocumentSnapshot>(
            stream: ref.snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: PBMCTheme.primaryColor,
                    strokeWidth: 2,
                  ).animate(
                    onPlay: (controller) => controller.repeat(),
                  ).rotate(duration: 1.seconds),
                );
              }

              if (!snap.hasData || !snap.data!.exists) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: Colors.white.withOpacity(0.8))
                          .animate()
                          .shake(duration: 600.ms),
                      const SizedBox(height: 20),
                      const Text(
                        'Request not found',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                );
              }

              final m = (snap.data!.data() ?? {}) as Map<String, dynamic>;
              final status = (m['status'] ?? 'pending').toString();
              // --- Notification logic ---
              if (_lastStatus != status && (status == 'accepted' || status == 'rejected' || status == 'paid')) {
                _lastStatus = status;
                Future.microtask(() {
                  if (status == 'accepted') {
                    LocalNotify.showInstant(
                      title: 'Request Accepted',
                      body: 'Doctor has accepted your therapy request.',
                    );
                  } else if (status == 'rejected') {
                    LocalNotify.showInstant(
                      title: 'Request Rejected',
                      body: 'Doctor has rejected your therapy request.',
                    );
                  } else if (status == 'paid') {
                    LocalNotify.showInstant(
                      title: 'Appointment Confirmed',
                      body: 'Your upcoming appointment is confirmed.',
                    );
                  }
                });
              }
              final doctorId = (m['doctorId'] ?? '').toString();
              final doctorName = (m['doctorName'] ?? '').toString();
              final fee = ((m['fee'] ?? 0) as num).toDouble();
              final slotLabel = (m['slotLabel'] ?? '').toString();
              final method = (m['method'] ?? 'video').toString();
              final createdAt = m['createdAt'] as Timestamp?;
              final updatedAt = m['updatedAt'] as Timestamp?;

              // Status configuration
              final statusConfig = _getStatusConfig(status);

              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status Header Card
                        _buildStatusCard(statusConfig, status),
                        const SizedBox(height: 24),

                        // Request Details Card
                        _buildDetailsCard(
                          doctorName: doctorName,
                          slotLabel: slotLabel,
                          method: method,
                          fee: fee,
                          createdAt: createdAt,
                          updatedAt: updatedAt,
                        ),
                        const SizedBox(height: 24),

                        // Status Message
                        _buildStatusMessage(statusConfig.message),
                        const Spacer(),
                      ].animate(interval: 100.ms).slideY(begin: 0.1).fadeIn(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(StatusConfig config, String status) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: config.color.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            config.icon,
            size: 48,
            color: config.color,
          ).animate().scale(duration: 600.ms),
          const SizedBox(height: 16),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: config.color,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard({
    required String doctorName,
    required String slotLabel,
    required String method,
    required double fee,
    required Timestamp? createdAt,
    required Timestamp? updatedAt,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Request Details',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            icon: Iconsax.profile_2user,
            title: 'Doctor',
            value: doctorName.isNotEmpty ? doctorName : 'Not assigned',
          ),
          const SizedBox(height: 12),
          _buildDetailRow(
            icon: Iconsax.calendar,
            title: 'Session Slot',
            value: slotLabel.isNotEmpty ? slotLabel : 'Not specified',
          ),
          const SizedBox(height: 12),
          _buildDetailRow(
            icon: method == 'video' ? Iconsax.video : Iconsax.microphone,
            title: 'Method',
            value: method.toUpperCase(),
          ),
          const SizedBox(height: 12),
          _buildDetailRow(
            icon: Iconsax.wallet,
            title: 'Fee',
            value: 'Rs ${fee.toStringAsFixed(0)}',
            valueStyle: TextStyle(
              fontWeight: FontWeight.bold,
              color: PBMCTheme.primaryColor,
            ),
          ),
          if (createdAt != null) ...[
            const SizedBox(height: 12),
            _buildDetailRow(
              icon: Iconsax.clock,
              title: 'Requested',
              value: _formatDateTime(createdAt.toDate()),
              valueStyle: const TextStyle(fontSize: 12),
            ),
          ],
          if (updatedAt != null && updatedAt != createdAt) ...[
            const SizedBox(height: 12),
            _buildDetailRow(
              icon: Iconsax.refresh,
              title: 'Last Updated',
              value: _formatDateTime(updatedAt.toDate()),
              valueStyle: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
    TextStyle? valueStyle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.white70,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: valueStyle ?? TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.white.withOpacity(0.7), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  StatusConfig _getStatusConfig(String status) {
    switch (status) {
      case 'pending':
        return StatusConfig(
          icon: Iconsax.clock,
          color: Colors.orange,
          message: 'Waiting for doctor approval. You will be notified once the doctor responds.',
        );
      case 'approved':
      case 'accepted':
        return StatusConfig(
          icon: Iconsax.tick_circle,
          color: Colors.green,
          message: 'Doctor accepted your request. Please proceed with payment to confirm your session.',
        );
      case 'rejected':
        return StatusConfig(
          icon: Iconsax.close_circle,
          color: Colors.red,
          message: 'Doctor rejected this request. You can create a new request with another doctor.',
        );
      case 'paid':
        return StatusConfig(
          icon: Iconsax.verify,
          color: Colors.green,
          message: 'Payment complete. Your session has been confirmed. Check your appointments for details.',
        );
      default:
        return StatusConfig(
          icon: Iconsax.info_circle,
          color: Colors.grey,
          message: 'Current status: $status',
        );
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class StatusConfig {
  final IconData icon;
  final Color color;
  final String message;

  StatusConfig({
    required this.icon,
    required this.color,
    required this.message,
  });
}