import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'RevisedUploadedPlan.dart';

class PlanRevisionScreen extends StatefulWidget {
  final String doctorId;

  const PlanRevisionScreen({super.key, required this.doctorId});

  @override
  State<PlanRevisionScreen> createState() => _PlanRevisionScreenState();
}

class _PlanRevisionScreenState extends State<PlanRevisionScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _revisions = [];
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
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
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _loadRevisions();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadRevisions() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('plan_revisions')
          .where('nutritionistId', isEqualTo: widget.doctorId)
          .get();

      final data = snapshot.docs.map((doc) {
        return {'id': doc.id, ...doc.data()};
      }).toList();

      setState(() {
        _revisions = data.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
      _animationController.forward();
    } catch (e) {
      debugPrint("Error fetching revisions: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _setStatus(String revisionId, String newStatus) async {
    await FirebaseFirestore.instance
        .collection('plan_revisions')
        .doc(revisionId)
        .update({'status': newStatus, 'updatedAt': Timestamp.now()});
  }

  Future<void> _onApprove(Map<String, dynamic> revision) async {
    // 1) Move to in-progress
    try {
      await _setStatus(revision['id'], 'in-progress');
    } catch (e) {
      debugPrint('Failed to set in-progress: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
      return;
    }

    // 2) Open upload screen (must upload to finish)
    final motherId = (revision['motherId'] ?? '').toString();
    if (motherId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Missing motherId on revision')),
      );
      return;
    }

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RevisionPlanUploadScreen(
          revisionId: revision['id'],
          motherId: motherId,
          nutritionistId: widget.doctorId,
          planTitle: (revision['planTitle'] ?? 'Plan Revision') as String,
          revisionText: (revision['revisionText'] ?? '') as String,
        ),
      ),
    );

    if (!mounted) return;
    _loadRevisions();
  }

  Future<void> _onReject(Map<String, dynamic> revision) async {
    try {
      await _setStatus(revision['id'], 'rejected');
      if (!mounted) return;
      _loadRevisions();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Revision rejected'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } catch (e) {
      debugPrint("Error updating revision status: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to update status'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    }
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'completed':
        chipColor = PBMCTheme.successColor;
        icon = Icons.check_circle;
        break;
      case 'pending':
        chipColor = PBMCTheme.warningColor;
        icon = Icons.access_time;
        break;
      case 'in-progress':
        chipColor = PBMCTheme.motherPrimary;
        icon = Icons.autorenew;
        break;
      case 'rejected':
        chipColor = PBMCTheme.errorColor;
        icon = Icons.cancel;
        break;
      default:
        chipColor = PBMCTheme.motherTextSecondary;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: chipColor),
          const SizedBox(width: 6),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: chipColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          color: PBMCTheme.motherDark,
          child: const SizedBox(height: 120),
        ).animate().shimmer(duration: 1000.ms);
      },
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
            "When mothers request revisions to their plans,\nthey will appear here",
            textAlign: TextAlign.center,
            style: TextStyle(color: PBMCTheme.textSecondary),
          ),
        ],
      ),
    );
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
          'Plan Revisions',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PBMCTheme.primaryGradient),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: PBMCTheme.motherSideGradient),
        child: AnimatedBuilder(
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
                        backgroundColor: PBMCTheme.motherDark,
                        color: PBMCTheme.motherPrimary,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _revisions.length,
                          itemBuilder: (context, index) {
                            final revision = _revisions[index];
                            final date = revision['timestamp'] != null
                                ? DateFormat(
                                    'MMM d, y • h:mm a',
                                  ).format(revision['timestamp'].toDate())
                                : 'Date not available';

                            return AnimatedBuilder(
                              animation: _animationController,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(
                                    0,
                                    50 * (1 - _fadeAnimation.value),
                                  ),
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
      ),
    );
  }

  Widget _buildRevisionCard(
    Map<String, dynamic> revision,
    String date,
    int index,
  ) {
    final status = (revision['status'] ?? 'pending').toString();

    return Card(
      elevation: 4,
      margin: EdgeInsets.only(bottom: 16, top: index == 0 ? 0 : 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: PBMCTheme.motherPrimary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color.fromARGB(
                    255,
                    252,
                    252,
                    252,
                  ).withOpacity(0.2),
                  child: Text(
                    revision['motherName']?.toString().substring(0, 1) ?? 'M',
                    style: const TextStyle(
                      color: Color.fromARGB(221, 221, 221, 221),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        revision['motherName'] ?? 'Mother',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color.fromARGB(221, 255, 255, 255),
                        ),
                      ),
                      Text(
                        revision['planTitle'] ?? 'Untitled Plan',
                        style: const TextStyle(
                          color: Color.fromARGB(137, 255, 255, 255),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(status),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              revision['revisionText'] ?? 'No revision message provided',
              style: const TextStyle(color: Color.fromARGB(221, 255, 255, 255)),
            ),
            const SizedBox(height: 12),
            Text(
              date,
              style: const TextStyle(
                color: Color.fromARGB(137, 245, 243, 243),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),

            // Actions
            if (status == 'pending')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _onApprove(revision), // -> upload screen
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: PBMCTheme.successColor),
                      ),
                      child: Text(
                        "Approve & Upload",
                        style: const TextStyle(color: PBMCTheme.successColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _onReject(revision),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: PBMCTheme.errorColor),
                      ),
                      child: Text(
                        "Reject",
                        style: const TextStyle(color: PBMCTheme.errorColor),
                      ),
                    ),
                  ),
                ],
              ),

            if (status == 'in-progress')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _onApprove(revision), // continue upload
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 240, 247, 245),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Continue Upload'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
