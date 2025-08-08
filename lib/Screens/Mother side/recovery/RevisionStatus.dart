import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/animation.dart';
import 'package:shimmer/shimmer.dart';

class MotherRevisionStatusScreen extends StatefulWidget {
  const MotherRevisionStatusScreen({super.key});

  @override
  State<MotherRevisionStatusScreen> createState() => _MotherRevisionStatusScreenState();
}

class _MotherRevisionStatusScreenState extends State<MotherRevisionStatusScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _revisions = [];
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _loadRevisions();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.5, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadRevisions() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('plan_revisions')
          .where('motherId', isEqualTo: user.uid)
          .get();

      final data = snapshot.docs.map((doc) {
        final docData = doc.data();
        return {
          ...docData,
          'id': doc.id,
        };
      }).toList();

      setState(() {
        _revisions = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading mother revisions: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openFile(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Cannot open file"),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: PBMCTheme.cardColor.withOpacity(0.5),
      highlightColor: PBMCTheme.cardColor.withOpacity(0.8),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            color: PBMCTheme.cardColor,
            child: const SizedBox(
              height: 150,
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_late,
            size: 80,
            color: PBMCTheme.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            "No Revision Requests",
            style: TextStyle(
              fontSize: 18,
              color: PBMCTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Your submitted revision requests will appear here",
            style: TextStyle(
              color: PBMCTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              // Navigate to plans screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text("View My Plans"),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return PBMCTheme.successColor;
      case 'in-progress':
        return PBMCTheme.warningColor;
      case 'pending':
        return PBMCTheme.secondaryColor;
      case 'rejected':
        return PBMCTheme.errorColor;
      default:
        return PBMCTheme.textSecondary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle;
      case 'in-progress':
        return Icons.autorenew;
      case 'pending':
        return Icons.access_time;
      case 'rejected':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text('Revision Status',style: TextStyle(
          color: Colors.white
        ),),
        backgroundColor: PBMCTheme.cardColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: _isLoading
                  ? _buildLoadingShimmer()
                  : _revisions.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                onRefresh: _loadRevisions,
                backgroundColor: PBMCTheme.cardColor,
                color: PBMCTheme.primaryColor,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _revisions.length,
                  itemBuilder: (context, index) {
                    final revision = _revisions[index];
                    final date = revision['timestamp'] != null
                        ? DateFormat('MMM d, y • h:mm a').format(revision['timestamp'].toDate())
                        : 'Date not available';

                    return AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, 50 * (1 - _fadeAnimation.value)),
                          child: Opacity(
                            opacity: _fadeAnimation.value,
                            child: child,
                          ),
                        );
                      },
                      child: _buildRevisionCard(revision, date, index),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRevisionCard(Map<String, dynamic> revision, String date, int index) {
    final statusColor = _getStatusColor(revision['status'] ?? 'pending');
    final statusIcon = _getStatusIcon(revision['status'] ?? 'pending');

    return Card(
      elevation: 4,
      margin: EdgeInsets.only(
        bottom: 16,
        top: index == 0 ? 0 : 8,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: PBMCTheme.cardColor.withOpacity(0.9),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    statusIcon,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        revision['planTitle'] ?? 'Untitled Plan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: PBMCTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Nutritionist: ${revision['nutritionistName'] ?? 'Unknown'}',
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                revision['status']?.toString().toUpperCase() ?? 'PENDING',
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              revision['revisionText'] ?? 'No revision message provided',
              style: TextStyle(
                color: PBMCTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (revision['revisionFileUrl'] != null) ...[
              OutlinedButton.icon(
                onPressed: () => _openFile(revision['revisionFileUrl']),
                icon: Icon(
                  Icons.attachment,
                  color: PBMCTheme.primaryColor,
                ),
                label: Text(
                  "View Attached File",
                  style: TextStyle(color: PBMCTheme.primaryColor),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  side: BorderSide(color: PBMCTheme.primaryColor),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              date,
              style: TextStyle(
                color: PBMCTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            if (revision['nutritionistResponse'] != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PBMCTheme.cardColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: PBMCTheme.primaryColor.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Nutritionist Response:",
                      style: TextStyle(
                        color: PBMCTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      revision['nutritionistResponse'],
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}