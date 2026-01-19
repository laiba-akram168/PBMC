import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PlanHistoryScreen extends StatefulWidget {
  const PlanHistoryScreen({super.key});

  @override
  State<PlanHistoryScreen> createState() => _PlanHistoryScreenState();
}

class _PlanHistoryScreenState extends State<PlanHistoryScreen> {
  List<Map<String, dynamic>> _plans = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('recovery_plans')
          .get();

      final data = snapshot.docs.map((doc) {
        final planData = doc.data();
        return {'id': doc.id, ...planData};
      }).toList();

      setState(() {
        _plans = data.cast<Map<String, dynamic>>();
        _isLoading = false;
        _hasError = false;
      });
    } catch (e) {
      print("Error fetching plans: $e");
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
          'Plan History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
        actions: [
          IconButton(
            icon: const Icon(Iconsax.refresh, color: Colors.white),
            onPressed: _fetchPlans,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Container(decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient), child: _isLoading
            ? Center(
                child: CircularProgressIndicator(color: PBMCTheme.motherPrimary),
              )
            : _hasError
            ? _buildErrorState()
            : _plans.isEmpty
            ? _buildEmptyState()
            : _buildPlanList(),
      ),
    );
  }

  Widget _buildPlanList() {
    return RefreshIndicator(
      onRefresh: _fetchPlans,
      color: PBMCTheme.motherPrimary,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _plans.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final plan = _plans[index];
          return _buildPlanCard(plan, index);
        },
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan, int index) {
    final formattedDate = DateFormat(
      'MMM d, y • h:mm a',
    ).format(plan['createdAt'].toDate());
    final fileSize = plan['fileSize'] != null
        ? '${(plan['fileSize'] / 1024).toStringAsFixed(1)} KB'
        : 'Size unknown';

    return Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _viewPlanDetails(plan),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PBMCTheme.motherDark,
                    PBMCTheme.motherDark.withOpacity(0.8),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        plan['fileType'] == 'pdf'
                            ? Iconsax.document
                            : Iconsax.gallery,
                        color: PBMCTheme.motherPrimary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          plan['planTitle'],
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Iconsax.calendar,
                        size: 16,
                        color: PBMCTheme.textSecondary.withOpacity(0.6),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Iconsax.document_download,
                        size: 16,
                        color: PBMCTheme.textSecondary.withOpacity(0.6),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        fileSize,
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: PBMCTheme.motherPrimary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'PKR ${plan['price']}',
                          style: TextStyle(
                            color: PBMCTheme.motherPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: () => _downloadPlan(plan),
                        icon: const Icon(Iconsax.import, size: 18),
                        label: const Text('Download'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PBMCTheme.motherPrimary,
                          foregroundColor: PBMCTheme.motherTextPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(delay: (100 * index).ms)
        .slideX(begin: 0.2, end: 0, curve: Curves.easeOut, duration: 300.ms);
  }

  Future<void> _downloadPlan(Map<String, dynamic> plan) async {
    final Uri url = Uri.parse(plan['fileUrl']);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not launch ${plan['fileName']}'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  void _viewPlanDetails(Map<String, dynamic> plan) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: PBMCTheme.motherDark,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                plan['planTitle'],
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: PBMCTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                icon: Iconsax.document,
                label: 'File Name',
                value: plan['fileName'],
              ),
              _buildDetailRow(
                icon: Iconsax.document_download,
                label: 'File Size',
                value: plan['fileSize'] != null
                    ? '${(plan['fileSize'] / 1024).toStringAsFixed(1)} KB'
                    : 'Unknown',
              ),
              _buildDetailRow(
                icon: Iconsax.money,
                label: 'Price',
                value: 'PKR ${plan['price']}',
              ),
              _buildDetailRow(
                icon: Iconsax.calendar,
                label: 'Uploaded',
                value: DateFormat(
                  'MMM d, y • h:mm a',
                ).format(plan['createdAt'].toDate()),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _downloadPlan(plan),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PBMCTheme.motherPrimary,
                    foregroundColor: PBMCTheme.motherTextPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Download Plan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: PBMCTheme.motherPrimary),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: PBMCTheme.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(fontSize: 14, color: PBMCTheme.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Iconsax.note_remove, size: 48, color: PBMCTheme.motherTextSecondary),
          const SizedBox(height: 16),
          Text(
            'No plans found',
            style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'Your purchased plans will appear here',
            style: TextStyle(color: PBMCTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Iconsax.warning_2, size: 48, color: PBMCTheme.errorColor),
          const SizedBox(height: 16),
          Text(
            'Failed to load plans',
            style: TextStyle(fontSize: 18, color: PBMCTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _fetchPlans,
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.motherPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
