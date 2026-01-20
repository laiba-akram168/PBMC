import 'dart:convert';
import 'dart:developer';
import 'dart:math' show min;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pbmc/core/local_notify.dart';
import 'package:http/http.dart' as http;
import 'package:animations/animations.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/utils/push_notification_helper.dart';

class TherapyScreen extends StatefulWidget {
  const TherapyScreen({super.key});

  @override
  State<TherapyScreen> createState() => _TherapyScreenState();
}

class _TherapyScreenState extends State<TherapyScreen> {
  final Map<String, bool> _animatedItems = {};
  final Map<String, String> _nameCache = {};
  final Set<String> _shownRequestIds = {};

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in as doctor.')),
      );
    }

    final q = FirebaseFirestore.instance
        .collection('therapy_requests')
        .where('doctorId', isEqualTo: uid)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Therapy Requests',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 4,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: q.snapshots(),
            builder: (_, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 3,
                  ),
                );
              }
              final docs = snap.data?.docs ?? [];
              // --- Notification logic ---
              for (final doc in docs) {
                final m = doc.data() as Map<String, dynamic>;
                final requestId = (m['id'] ?? doc.id).toString();
                final status = (m['status'] ?? 'pending').toString();
                if (!_shownRequestIds.contains(requestId)) {
                  _shownRequestIds.add(requestId);
                  // Only notify for 'pending' requests
                  if (status == 'pending') {
                    final patientName = (m['motherName'] ?? 'Mother')
                        .toString();
                    final slot = (m['slotLabel'] ?? '').toString();
                    LocalNotify.showInstant(
                      title: 'New Therapy Request',
                      body: 'Request from $patientName for $slot.',
                    );
                  }
                }
                // Notify doctor when payment is confirmed
                if (status == 'paid' &&
                    !_animatedItems.containsKey('paid-$requestId')) {
                  _animatedItems['paid-$requestId'] = true;
                  // Fetch doctor and mother details
                  final doctorId = (m['doctorId'] ?? '').toString();
                  final motherId = (m['motherId'] ?? '').toString();
                  final slotLabel = (m['slotLabel'] ?? '').toString();
                  final method = (m['method'] ?? '').toString();
                  final fee =
                      double.tryParse(m['fee']?.toString() ?? '0') ?? 0.0;
                  Future(() async {
                    final doctorSnap = await FirebaseFirestore.instance
                        .collection('Doctors')
                        .doc(doctorId)
                        .get();
                    final doctorEmail = doctorSnap.data()?['email'] ?? '';
                    final doctorName = doctorSnap.data()?['name'] ?? '';
                    final motherSnap = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(motherId)
                        .get();
                    final motherEmail = motherSnap.data()?['email'] ?? '';
                    final motherName = motherSnap.data()?['displayName'] ?? '';
                    await sendSessionConfirmationEmail(
                      sendGridApiKey:
                          'YOUR_SENDGRID_API_KEY', // TODO: Secure this
                      doctorEmail: doctorEmail,
                      motherEmail: motherEmail,
                      doctorName: doctorName,
                      motherName: motherName,
                      slotLabel: slotLabel,
                      method: method,
                      fee: fee,
                    );
                  });
                }
              }
              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No requests yet.',
                    style: TextStyle(
                      color: Color.fromARGB(255, 44, 74, 62),
                      fontSize: 18,
                    ),
                  ),
                );
              }

              // Collect unique motherIds to lookup names in one go
              final motherIds = <String>{
                for (final d in docs)
                  ((d.data() as Map<String, dynamic>)['motherId'] ?? '')
                      .toString(),
              }..removeWhere((id) => id.isEmpty);

              return FutureBuilder<Map<String, String>>(
                future: _fetchMotherNamesWithCache(motherIds.toList()),
                builder: (_, nameSnap) {
                  final names = nameSnap.data ?? const <String, String>{};

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, i) {
                      final doc = docs[i];
                      final m = doc.data() as Map<String, dynamic>;
                      final requestId = (m['id'] ?? doc.id).toString();
                      final motherId = (m['motherId'] ?? '').toString();

                      // Reveal animation: cascade effect
                      _animatedItems.putIfAbsent(requestId, () => false);
                      if (!_animatedItems[requestId]!) {
                        Future.delayed(Duration(milliseconds: 90 * i), () {
                          if (mounted) {
                            setState(() => _animatedItems[requestId] = true);
                          }
                        });
                      }

                      final patient = _firstNonEmpty([
                        names[motherId],
                        (m['motherName'] ?? '').toString(),
                        (m['name'] ?? '').toString(),
                        'Mother',
                      ]);

                      final slot = (m['slotLabel'] ?? '').toString();
                      final method = (m['method'] ?? 'video').toString();
                      final fee = ((m['fee'] ?? 0) as num).toDouble();
                      final status = (m['status'] ?? 'pending').toString();
                      final msg = (m['message'] ?? '').toString();
                      final createdAt = (m['createdAt'] as Timestamp?)
                          ?.toDate();

                      final visible = _animatedItems[requestId] == true;

                      return AnimatedOpacity(
                        opacity: visible ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOut,
                        child: AnimatedPadding(
                          duration: const Duration(milliseconds: 350),
                          padding: visible
                              ? EdgeInsets.zero
                              : const EdgeInsets.only(top: 50),
                          child: OpenContainer(
                            // Make the closed card background green
                            closedColor: PBMCTheme.motherPrimary,
                            openColor: Colors.white,
                            closedElevation: 0,
                            // looks better with translucent background
                            closedShape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 550,
                            ),

                            closedBuilder: (_, openContainer) {
                              return _buildRequestCard(
                                patient: patient,
                                slot: slot,
                                method: method,
                                fee: fee,
                                status: status,
                                msg: msg,
                                createdAt: createdAt,
                                isPending: status == 'pending',
                                openContainer: openContainer,
                                requestId: requestId,
                                motherId: motherId,
                              );
                            },

                            openBuilder: (_, closeContainer) {
                              return _buildRequestDetails(
                                patient: patient,
                                slot: slot,
                                method: method,
                                fee: fee,
                                status: status,
                                msg: msg,
                                createdAt: createdAt,
                                requestId: requestId,
                                motherId: motherId,
                                closeContainer: closeContainer,
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  // ---------- UI Components ----------

  Widget _buildRequestCard({
    required String patient,
    required String slot,
    required String method,
    required double fee,
    required String status,
    required String msg,
    required DateTime? createdAt,
    required bool isPending,
    required VoidCallback openContainer,
    required String requestId,
    required String motherId,
  }) {
    final statusColor = _getStatusColor(status);

    return Card(
      elevation: 4,
      color: PBMCTheme.motherPrimary, // Green card color
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: openContainer,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      patient,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white, // Match detail card text color
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor, // Use status color for text
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Slot/time
              Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.white70),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      slot,
                      style: TextStyle(
                        color: Colors.white70, // Lighter text color
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Method + Fee
              Row(
                children: [
                  Icon(
                    method == 'video' ? Icons.videocam : Icons.phone,
                    size: 16,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    method == 'video'
                        ? 'Video Consultation'
                        : 'Phone Consultation',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const Spacer(),
                  Text(
                    'Rs ${fee.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white, // White text for fee
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              // Patient's note
              if (msg.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Note: $msg',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              // Actions
              if (isPending) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildActionButton(
                      icon: Icons.close,
                      color: Colors.red,
                      tooltip: 'Reject',
                      onPressed: () async {
                        await _setStatus(requestId, 'rejected');
                        // Send push notification to mother (works even when app is closed)
                        final docSnap = await FirebaseFirestore.instance
                            .collection('Doctors')
                            .doc(FirebaseAuth.instance.currentUser?.uid)
                            .get();
                        final doctorName = docSnap.data()?['name'] ?? 'Doctor';
                        await PushNotificationHelper.notifyMotherRequestStatus(
                          motherId: motherId,
                          status: 'rejected',
                          doctorName: doctorName,
                          slotLabel: slot,
                        );
                        await LocalNotify.showInstant(
                          title: 'Request Rejected',
                          body: 'You have rejected the therapy request.',
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildActionButton(
                      icon: Icons.check,
                      color: Colors.green,
                      tooltip: 'Accept',
                      onPressed: () async {
                        await _setStatus(requestId, 'accepted');
                        // Send push notification to mother (works even when app is closed)
                        final docSnap = await FirebaseFirestore.instance
                            .collection('Doctors')
                            .doc(FirebaseAuth.instance.currentUser?.uid)
                            .get();
                        final doctorName = docSnap.data()?['name'] ?? 'Doctor';
                        await PushNotificationHelper.notifyMotherRequestStatus(
                          motherId: motherId,
                          status: 'accepted',
                          doctorName: doctorName,
                          slotLabel: slot,
                        );
                        await LocalNotify.showInstant(
                          title: 'Request Accepted',
                          body: 'You have accepted the therapy request.',
                        );
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }

  Widget _buildRequestDetails({
    required String patient,
    required String slot,
    required String method,
    required double fee,
    required String status,
    required String msg,
    required DateTime? createdAt,
    required String requestId,
    required String motherId,
    required VoidCallback closeContainer,
  }) {
    final statusColor = _getStatusColor(status);
    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('hh:mm a');

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Request Details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: closeContainer,
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 4,
                color: Colors.white.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              patient,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: statusColor.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Request Information
                      _buildDetailItem(
                        icon: Icons.calendar_today,
                        title: 'Appointment Date',
                        value: createdAt != null
                            ? dateFormat.format(createdAt)
                            : 'Not specified',
                      ),

                      _buildDetailItem(
                        icon: Icons.access_time,
                        title: 'Time Slot',
                        value: slot,
                      ),

                      _buildDetailItem(
                        icon: method == 'video' ? Icons.videocam : Icons.phone,
                        title: 'Consultation Method',
                        value: method == 'video' ? 'Video Call' : 'Phone Call',
                      ),

                      _buildDetailItem(
                        icon: Icons.attach_money,
                        title: 'Consultation Fee',
                        value: 'Rs ${fee.toStringAsFixed(0)}',
                      ),

                      if (msg.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Patient Message:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: Text(
                            msg,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Additional Information Card
              Card(
                elevation: 4,
                color: Colors.white.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Additional Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildInfoRow('Request ID', requestId),
                      _buildInfoRow('Mother ID', motherId),
                      _buildInfoRow(
                        'Request Date',
                        createdAt != null
                            ? '${dateFormat.format(createdAt)} at ${timeFormat.format(createdAt)}'
                            : 'Not available',
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              if (status == 'pending') ...[
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await _setStatus(requestId, 'rejected');
                          // Send push notification to mother (works even when app is closed)
                          final docSnap = await FirebaseFirestore.instance
                              .collection('Doctors')
                              .doc(FirebaseAuth.instance.currentUser?.uid)
                              .get();
                          final doctorName =
                              docSnap.data()?['name'] ?? 'Doctor';
                          await PushNotificationHelper.notifyMotherRequestStatus(
                            motherId: motherId,
                            status: 'rejected',
                            doctorName: doctorName,
                            slotLabel: slot,
                          );
                          await LocalNotify.showInstant(
                            title: 'Request Rejected',
                            body: 'You have rejected the therapy request.',
                          );
                          closeContainer();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.close, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'REJECT REQUEST',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await _setStatus(requestId, 'accepted');
                          // Send push notification to mother (works even when app is closed)
                          final docSnap = await FirebaseFirestore.instance
                              .collection('Doctors')
                              .doc(FirebaseAuth.instance.currentUser?.uid)
                              .get();
                          final doctorName =
                              docSnap.data()?['name'] ?? 'Doctor';
                          await PushNotificationHelper.notifyMotherRequestStatus(
                            motherId: motherId,
                            status: 'accepted',
                            doctorName: doctorName,
                            slotLabel: slot,
                          );
                          await LocalNotify.showInstant(
                            title: 'Request Accepted',
                            body: 'You have accepted the therapy request.',
                          );
                          closeContainer();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'ACCEPT REQUEST',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // Status-specific information
              if (status != 'pending') ...[
                const SizedBox(height: 20),
                Card(
                  elevation: 4,
                  color: statusColor.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          status == 'accepted'
                              ? Icons.check_circle
                              : status == 'rejected'
                              ? Icons.cancel
                              : Icons.info,
                          color: statusColor,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            status == 'accepted'
                                ? 'This request has been accepted. Waiting for patient confirmation.'
                                : status == 'rejected'
                                ? 'This request has been rejected.'
                                : 'This request is being processed.',
                            style: TextStyle(color: statusColor, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.white),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Future<void> _setStatus(String requestId, String status) async {
    await FirebaseFirestore.instance
        .collection('therapy_requests')
        .doc(requestId)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> _notify({
    required String toUserId,
    required String title,
    required String body,
    bool alsoCallBackend = false,
  }) async {
    // Use local notification instead of Firestore
    await LocalNotify.showInstant(title: title, body: body);

    log('✅ [LOCAL_NOTIF] Notification shown: $title - $body');

    if (alsoCallBackend) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(toUserId)
          .get();
      final fcmToken = userDoc.data()?['fcmToken'] as String?;
      if (fcmToken != null && fcmToken.isNotEmpty) {
        const backendBaseUrl = String.fromEnvironment(
          'https://asia-south1-pbmc-fd391.cloudfunctions.net/',
          defaultValue: 'http://10.0.2.2:8080',
        );
        final url = Uri.parse('$backendBaseUrl/sendNotification');
        await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'fcmToken': fcmToken,
            'title': title,
            'body': body,
          }),
        );
      }
    }
  }

  Future<void> sendSessionConfirmationEmail({
    required String sendGridApiKey,
    required String doctorEmail,
    required String motherEmail,
    required String doctorName,
    required String motherName,
    required String slotLabel,
    required String method,
    required double fee,
  }) async {
    final url = Uri.parse('https://api.sendgrid.com/v3/mail/send');
    final sessionDetails =
        '''\nSession Confirmed!\nDoctor: $doctorName\nMother: $motherName\nDate/Slot: $slotLabel\nMethod: $method\nFee: Rs $fee\n''';

    final emailBody = {
      "personalizations": [
        {
          "to": [
            {"email": doctorEmail},
            {"email": motherEmail},
          ],
          "subject": "Upcoming Appointment Confirmed",
        },
      ],
      "from": {"email": "your_verified_sendgrid_email@example.com"},
      "content": [
        {
          "type": "text/plain",
          "value": "Your upcoming appointment is confirmed.\n$sessionDetails",
        },
      ],
    };

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $sendGridApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(emailBody),
    );

    if (response.statusCode == 202) {
      print('Emails sent successfully');
    } else {
      print('Failed to send emails: \\${response.body}');
    }
  }

  Future<Map<String, String>> _fetchMotherNamesWithCache(
    List<String> ids,
  ) async {
    final need = ids.where((id) => !_nameCache.containsKey(id)).toList();
    if (need.isEmpty) return Map<String, String>.from(_nameCache);

    final usersFound = await _fetchNamesFromCollection('users', need);
    _nameCache.addAll(usersFound);

    final missing = need.where((id) => !_nameCache.containsKey(id)).toList();
    if (missing.isNotEmpty) {
      final mothersFound = await _fetchNamesFromCollection('Mothers', missing);
      _nameCache.addAll(mothersFound);
    }

    for (final id in need) {
      _nameCache.putIfAbsent(id, () => 'Mother');
    }

    return Map<String, String>.from(_nameCache);
  }

  Future<Map<String, String>> _fetchNamesFromCollection(
    String collection,
    List<String> ids,
  ) async {
    final result = <String, String>{};

    for (int i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, min(i + 10, ids.length));
      final snap = await FirebaseFirestore.instance
          .collection(collection)
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final d in snap.docs) {
        final data = d.data();
        result[d.id] = _pickReadableName(data);
      }
    }
    return result;
  }

  String _pickReadableName(Map<String, dynamic> data) {
    final candidates = <String>[
      (data['displayName'] ?? '').toString(),
      (data['name'] ?? '').toString(),
      (data['fullName'] ?? '').toString(),
      (data['firstName'] != null || data['lastName'] != null)
          ? '${(data['firstName'] ?? '').toString()} ${(data['lastName'] ?? '').toString()}'
                .trim()
          : '',
      (data['profile'] is Map && (data['profile']['name'] ?? '') is String)
          ? data['profile']['name'] as String
          : '',
      (data['motherName'] ?? '').toString(),
    ];

    for (final s in candidates) {
      if (s.trim().isNotEmpty) return s.trim();
    }
    return 'Mother';
  }

  String _firstNonEmpty(List<String?> options) {
    for (final s in options) {
      if (s != null && s.trim().isNotEmpty) return s.trim();
    }
    return '';
  }
}
