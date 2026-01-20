import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'Dashboard.dart';
import 'PaymentSelection.dart';
import 'RequestStatus.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final List<AnimationController> _cardControllers = [];
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOutCirc,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    for (var c in _cardControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _initCardAnims(int count) {
    for (var c in _cardControllers) {
      c.dispose();
    }
    _cardControllers.clear();

    for (int i = 0; i < count; i++) {
      final c = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 500),
      );
      _cardControllers.add(c);
      Future.delayed(Duration(milliseconds: i * 100), () {
        if (mounted) c.forward();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        backgroundColor: PBMCTheme.cardColor,
        body: PBMCTheme.buildBackground(
          child: const Center(
            child: Text(
              'Please sign in to view your requests',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ),
      );
    }

    final query = FirebaseFirestore.instance
        .collection('therapy_requests')
        .where('motherId', isEqualTo: uid)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Therapy Requests',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: PBMCTheme.buildBackground(
          child: StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                );
              }

              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'You have not made any requests yet',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                );
              }

              if (_cardControllers.length != docs.length) {
                _initCardAnims(docs.length);
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (_, i) {
                  if (i >= _cardControllers.length)
                    return const SizedBox.shrink();
                  return AnimatedBuilder(
                    animation: _cardControllers[i],
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, 50 * (1 - _cardControllers[i].value)),
                      child: Opacity(
                        opacity: _cardControllers[i].value,
                        child: child,
                      ),
                    ),
                    child: _RequestCard(
                      doc: docs[i],
                      navigating: _navigating,
                      onSetNavigating: (v) => setState(() => _navigating = v),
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

class _RequestCard extends StatelessWidget {
  final DocumentSnapshot doc;
  final bool navigating;
  final ValueChanged<bool> onSetNavigating;

  const _RequestCard({
    required this.doc,
    required this.navigating,
    required this.onSetNavigating,
  });

  @override
  Widget build(BuildContext context) {
    final m = (doc.data() ?? {}) as Map<String, dynamic>;
    final status = (m['status'] ?? 'pending').toString().toLowerCase();
    final doctorName = (m['doctorName'] ?? '').toString();
    final doctorImage = (m['doctorImage'] ?? '').toString();
    final slotLabel = (m['slotLabel'] ?? '').toString();
    final method = (m['method'] ?? 'video').toString();
    final fee = ((m['fee'] ?? 0) as num).toDouble();
    final requestId = (m['id'] ?? doc.id).toString();
    final doctorId = (m['doctorId'] ?? '').toString();

    final isPaid = status == 'paid';
    final canPay =
        !isPaid &&
        (status == 'approved' ||
            status == 'accepted' ||
            status == 'awaiting_payment');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: PBMCTheme.primaryColor.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Hero(
                  tag: 'doctor-avatar-request-$doctorId',
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PBMCTheme.primaryColor,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: doctorImage.isNotEmpty
                          ? Image.network(
                              doctorImage,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.person,
                                size: 28,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.person,
                              size: 28,
                              color: Colors.white,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctorName.isNotEmpty ? doctorName : 'Psychiatrist',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        slotLabel,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            _methodIcon(method),
                            size: 16,
                            color: PBMCTheme.primaryColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${method.replaceAll('_', ' ')} • Rs ${fee.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      if (requestId.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Invalid request ID.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              RequestStatusScreen(requestId: requestId),
                        ),
                      );
                    },
                    icon: const Icon(Icons.info_outline, color: Colors.white),
                    label: const Text(
                      'View Status',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (!canPay || navigating)
                        ? null
                        : () async {
                            onSetNavigating(true);
                            try {
                              // ✅ IMPORTANT: pass the EXISTING requestId (NOT a new UUID)
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PaymentSelectionScreen(
                                    requestId: requestId,
                                    doctorId: doctorId,
                                    doctorName: doctorName,
                                    amount: fee,
                                    slotLabel: slotLabel,
                                    method: method,
                                  ),
                                ),
                              );
                            } finally {
                              onSetNavigating(false);
                            }
                          },
                    icon: Icon(isPaid ? Icons.check_circle : Icons.payment),
                    label: navigating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : Text(isPaid ? 'Paid' : 'Pay Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPaid
                          ? Colors.green
                          : const Color.fromARGB(255, 232, 233, 232),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static IconData _methodIcon(String m) {
    switch (m) {
      case 'video':
        return Icons.videocam;
      case 'audio':
        return Icons.mic;
      case 'in_person':
        return Icons.person_pin;
      default:
        return Icons.help_outline;
    }
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  Color _bg() {
    switch (status) {
      case 'pending':
        return Colors.orange.withOpacity(0.2);
      case 'approved':
      case 'accepted':
        return Colors.green.withOpacity(0.2);
      case 'rejected':
        return Colors.red.withOpacity(0.2);
      case 'paid':
        return Colors.blue.withOpacity(0.2);
      case 'completed':
        return Colors.purple.withOpacity(0.2);
      default:
        return Colors.grey.withOpacity(0.2);
    }
  }

  Color _fg() {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'approved':
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'paid':
        return Colors.blue;
      case 'completed':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _label() {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'approved':
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'paid':
        return 'Paid';
      case 'completed':
        return 'Completed';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _bg(),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _fg().withOpacity(0.3), width: 1),
      ),
      child: Text(
        _label(),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: _fg(),
          fontSize: 12,
        ),
      ),
    );
  }
}
