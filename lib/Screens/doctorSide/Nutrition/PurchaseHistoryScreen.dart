import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  String _doctorId = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDoctorId();
  }

  Future<void> _fetchDoctorId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _doctorId = user.uid;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      DateTime date;
      if (timestamp is Timestamp) {
        date = timestamp.toDate();
      } else if (timestamp is String) {
        date = DateTime.parse(timestamp);
      } else {
        return 'N/A';
      }
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return 'N/A';
    }
  }

  String _formatCurrency(dynamic price) {
    if (price == null) return 'PKR 0';
    try {
      final amount = price is num ? price : double.tryParse('$price') ?? 0;
      return 'PKR ${amount.toStringAsFixed(0)}';
    } catch (e) {
      return 'PKR 0';
    }
  }

  Color _getStatusColor(String? status) {
    final s = status?.toLowerCase().trim() ?? '';
    switch (s) {
      case 'completed':
      case 'paid':
        return PBMCTheme.successColor;
      case 'pending':
      case 'unpaid':
        return PBMCTheme.warningColor;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: PBMCTheme.scaffoldBackground,
        appBar: AppBar(
          backgroundColor: PBMCTheme.motherDark,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Purchase History',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          flexibleSpace: Container(
            decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
          ),
        ),
        body: Center(
          child: CircularProgressIndicator(color: PBMCTheme.motherPrimary),
        ),
      );
    }

    if (_doctorId.isEmpty) {
      return Scaffold(
        backgroundColor: PBMCTheme.scaffoldBackground,
        appBar: AppBar(
          backgroundColor: PBMCTheme.motherDark,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Purchase History',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          flexibleSpace: Container(
            decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
          ),
        ),
        body: Center(
          child: Text(
            'Please log in to view purchase history',
            style: TextStyle(color: PBMCTheme.textSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: PBMCTheme.motherDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Purchase History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('purchased_plans')
              .where('nutritionistId', isEqualTo: _doctorId)
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: PBMCTheme.motherPrimary),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: PBMCTheme.errorColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading purchases',
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            final purchases = snapshot.data?.docs ?? [];

            if (purchases.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Iconsax.shopping_cart,
                      size: 80,
                      color: PBMCTheme.textSecondary.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No purchases yet',
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Purchases from patients will appear here',
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: purchases.length,
              itemBuilder: (context, index) {
                final doc = purchases[index];
                final data = doc.data() as Map<String, dynamic>;

                final motherId = data['motherId']?.toString() ?? '';
                final planTitle =
                    data['planTitle']?.toString() ?? 'Untitled Plan';
                final planDescription =
                    data['planDescription']?.toString() ?? '';
                final price = data['price'];
                final timestamp = data['timestamp'];
                final paymentStatus =
                    data['paymentStatus']?.toString() ?? 'N/A';
                final status = data['status']?.toString() ?? 'N/A';

                return FutureBuilder<String>(
                  future: _fetchMotherName(motherId),
                  builder: (context, nameSnapshot) {
                    final motherName = nameSnapshot.data ?? 'Loading...';

                    return _buildPurchaseCard(
                      motherName: motherName,
                      planTitle: planTitle,
                      planDescription: planDescription,
                      price: price,
                      timestamp: timestamp,
                      paymentStatus: paymentStatus,
                      status: status,
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<String> _fetchMotherName(String motherId) async {
    if (motherId.isEmpty) return 'Unknown Patient';

    try {
      // Try mother-profiles collection first
      var doc = await FirebaseFirestore.instance
          .collection('mother-profiles')
          .doc(motherId)
          .get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          final name =
              (data['name'] ?? data['fullName'] ?? data['displayName'] ?? '')
                  .toString()
                  .trim();
          if (name.isNotEmpty) return name;
        }
      }

      // Fallback to users collection
      doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(motherId)
          .get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          // Try combining firstName and lastName
          final firstName = (data['firstName'] ?? '').toString().trim();
          final lastName = (data['lastName'] ?? '').toString().trim();
          final combined = [
            firstName,
            lastName,
          ].where((x) => x.isNotEmpty).join(' ');

          if (combined.isNotEmpty) return combined;

          // Fallback to other name fields
          final name =
              (data['name'] ?? data['displayName'] ?? data['username'] ?? '')
                  .toString()
                  .trim();
          if (name.isNotEmpty) return name;
        }
      }

      return 'Unknown Patient';
    } catch (e) {
      print('Error fetching mother name: $e');
      return 'Unknown Patient';
    }
  }

  Widget _buildPurchaseCard({
    required String motherName,
    required String planTitle,
    required String planDescription,
    required dynamic price,
    required dynamic timestamp,
    required String paymentStatus,
    required String status,
  }) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: PBMCTheme.motherDark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Patient name and purchase date
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: PBMCTheme.motherPrimary.withOpacity(0.15),
                  child: Text(
                    motherName.isNotEmpty ? motherName[0].toUpperCase() : 'P',
                    style: TextStyle(
                      color: PBMCTheme.motherPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        motherName,
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Iconsax.calendar,
                            size: 14,
                            color: PBMCTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(timestamp),
                            style: TextStyle(
                              color: PBMCTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Price badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: PBMCTheme.motherPrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _formatCurrency(price),
                    style: TextStyle(
                      color: PBMCTheme.motherPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Plan details
            Row(
              children: [
                Icon(
                  Iconsax.document_text,
                  size: 18,
                  color: PBMCTheme.motherPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    planTitle,
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            if (planDescription.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                planDescription,
                style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 16),

            // Status badges
            Row(
              children: [
                // Payment Status
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(paymentStatus).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _getStatusColor(paymentStatus),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        paymentStatus.toLowerCase() == 'paid'
                            ? Icons.check_circle
                            : Icons.pending,
                        size: 14,
                        color: _getStatusColor(paymentStatus),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Payment: ${paymentStatus.toUpperCase()}',
                        style: TextStyle(
                          color: _getStatusColor(paymentStatus),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Plan Status
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _getStatusColor(status),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        status.toLowerCase() == 'completed'
                            ? Icons.check_circle
                            : Icons.hourglass_empty,
                        size: 14,
                        color: _getStatusColor(status),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Status: ${status.toUpperCase()}',
                        style: TextStyle(
                          color: _getStatusColor(status),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
