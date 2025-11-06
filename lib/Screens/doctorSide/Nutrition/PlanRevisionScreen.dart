import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'RevisedUploadedPlan.dart';

class PlanRevisionScreen extends StatefulWidget {
  final String
  doctorId; // MUST be the same UID the mother saved as nutritionistId

  const PlanRevisionScreen({super.key, required this.doctorId});

  @override
  State<PlanRevisionScreen> createState() => _PlanRevisionScreenState();
}

class _PlanRevisionScreenState extends State<PlanRevisionScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _revisions = [];
  bool _isLoading = true;
  StreamSubscription<QuerySnapshot>? _revisionsSub;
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

    debugPrint('🟦 PlanRevisionScreen init with doctorId=${widget.doctorId}');
    if ((widget.doctorId).isEmpty) {
      debugPrint('   ⚠️ doctorId is EMPTY — queries will return 0 docs.');
    }

    _attachRevisionsListener();
  }

  void _attachRevisionsListener() {
    final base = FirebaseFirestore.instance.collection('plan_revisions');

    // Main query (requires composite index on nutritionistId ASC + timestamp DESC)
    final q = base
        .where('nutritionistId', isEqualTo: widget.doctorId)
        .orderBy('timestamp', descending: true);

    debugPrint(
      '📡 Attaching Firestore listener for nutritionistId=${widget.doctorId} ...',
    );

    _revisionsSub = q.snapshots().listen(
      (snapshot) {
        debugPrint('📡 Listener triggered! docs=${snapshot.docs.length}');
        for (final d in snapshot.docs) {
          debugPrint(
            '   ➜ docId=${d.id} status=${d['status']} mother=${d['motherName']} '
            'ts=${d.data().containsKey('timestamp') ? d['timestamp'] : 'missing'}',
          );
        }

        final data = snapshot.docs
            .map((d) => {'id': d.id, ...d.data()})
            .toList();
        if (!mounted) return;
        setState(() {
          _revisions = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
        _animationController.forward();
      },
      onError: (error) async {
        debugPrint('❌ LISTENER ERROR: $error');
        debugPrint('   ➜ Trying FALLBACK (no orderBy)...');

        try {
          final fb = await base
              .where('nutritionistId', isEqualTo: widget.doctorId)
              .get();

          debugPrint('   ➜ Fallback returned ${fb.docs.length} docs');
          final data = fb.docs.map((d) => {'id': d.id, ...d.data()}).toList();

          // Local sort by timestamp desc if present
          data.sort((a, b) {
            final ta = a['timestamp'];
            final tb = b['timestamp'];
            if (ta == null && tb == null) return 0;
            if (ta == null) return 1;
            if (tb == null) return -1;
            return (tb as Timestamp).compareTo(ta as Timestamp);
          });

          if (!mounted) return;
          setState(() {
            _revisions = List<Map<String, dynamic>>.from(data);
            _isLoading = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Using fallback query. Create Firestore index for nutritionistId + timestamp to enable live ordering.',
                ),
              ),
            );
          }
        } catch (e2) {
          debugPrint('❌ Fallback query also failed: $e2');
          if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to load revisions: $e2'),
                backgroundColor: PBMCTheme.errorColor,
              ),
            );
          }
        }
      },
    );
  }

  @override
  void dispose() {
    _revisionsSub?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _refreshRevisions() async {
    setState(() => _isLoading = true);
    debugPrint('🔄 Manual refresh triggered...');
    try {
      final q = await FirebaseFirestore.instance
          .collection('plan_revisions')
          .where('nutritionistId', isEqualTo: widget.doctorId)
          .orderBy('timestamp', descending: true)
          .get();

      debugPrint('   ➜ Refresh returned ${q.docs.length} docs');
      if (!mounted) return;
      setState(() {
        _revisions = q.docs
            .map((doc) => {'id': doc.id, ...doc.data()})
            .cast<Map<String, dynamic>>()
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('   ⚠️ Refresh main query failed: $e');
      // Fallback without orderBy
      try {
        final fb = await FirebaseFirestore.instance
            .collection('plan_revisions')
            .where('nutritionistId', isEqualTo: widget.doctorId)
            .get();

        debugPrint('   ➜ Refresh fallback returned ${fb.docs.length} docs');
        final data = fb.docs.map((d) => {'id': d.id, ...d.data()}).toList();

        data.sort((a, b) {
          final ta = a['timestamp'];
          final tb = b['timestamp'];
          if (ta == null && tb == null) return 0;
          if (ta == null) return 1;
          if (tb == null) return -1;
          return (tb as Timestamp).compareTo(ta as Timestamp);
        });

        if (!mounted) return;
        setState(() {
          _revisions = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      } catch (e2) {
        debugPrint('   ❌ Refresh fallback failed: $e2');
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _setStatus(String revisionId, String newStatus) async {
    debugPrint('✏️ Updating status: id=$revisionId -> $newStatus');
    await FirebaseFirestore.instance
        .collection('plan_revisions')
        .doc(revisionId)
        .update({'status': newStatus, 'updatedAt': Timestamp.now()});
    debugPrint('✅ Status updated');
  }

  Future<void> _onApprove(Map<String, dynamic> revision) async {
    final id = revision['id'];
    debugPrint('🟢 Approving revision id=$id');
    try {
      await _setStatus(id, 'in-progress');
    } catch (e) {
      debugPrint('❌ Failed to set in-progress: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start: $e'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
      return;
    }

    final motherId = (revision['motherId'] ?? '').toString();
    if (motherId.isEmpty) {
      debugPrint('❌ motherId missing on revision id=$id');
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
          revisionId: id,
          motherId: motherId,
          nutritionistId: widget.doctorId,
          planTitle: (revision['planTitle'] ?? 'Plan Revision') as String,
          revisionText: (revision['revisionText'] ?? '') as String,
        ),
      ),
    );

    if (!mounted) return;
    _refreshRevisions();
  }

  Future<void> _onReject(Map<String, dynamic> revision) async {
    final id = revision['id'];
    debugPrint('🔴 Rejecting revision id=$id');
    try {
      await _setStatus(id, 'rejected');
      if (!mounted) return;
      _refreshRevisions();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Revision rejected'),
          backgroundColor: PBMCTheme.errorColor,
        ),
      );
    } catch (e) {
      debugPrint('❌ Error updating revision status: $e');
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
        chipColor = PBMCTheme.primaryColor;
        icon = Icons.autorenew;
        break;
      case 'rejected':
        chipColor = PBMCTheme.errorColor;
        icon = Icons.cancel;
        break;
      default:
        chipColor = PBMCTheme.secondaryColor;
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
          color: PBMCTheme.cardColor,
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
      backgroundColor: PBMCTheme.cardColor,
      appBar: AppBar(
        title: const Text(
          'Plan Revisions',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.primaryColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: PBMCTheme.buildBackground(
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
                        onRefresh: _refreshRevisions,
                        backgroundColor: PBMCTheme.cardColor,
                        color: PBMCTheme.primaryColor,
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
      color: PBMCTheme.primaryColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: PBMCTheme.primaryColor.withOpacity(0.2),
                  child: Text(
                    (revision['motherName']?.toString().isNotEmpty == true)
                        ? revision['motherName'].toString().substring(0, 1)
                        : 'M',
                    style: TextStyle(
                      color: PBMCTheme.primaryColor,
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
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: PBMCTheme.textPrimary,
                        ),
                      ),
                      Text(
                        revision['planTitle'] ?? 'Untitled Plan',
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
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
              style: TextStyle(color: PBMCTheme.textPrimary),
            ),
            const SizedBox(height: 12),
            if ((revision['revisionFileUrl'] ?? '').toString().isNotEmpty)
              Row(
                children: [
                  Icon(
                    Icons.attach_file,
                    color: PBMCTheme.textSecondary,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      revision['revisionFileUrl'],
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        decoration: TextDecoration.underline,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Text(
              date,
              style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 12),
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
                        style: TextStyle(color: PBMCTheme.successColor),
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
                        style: TextStyle(color: PBMCTheme.errorColor),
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
                    backgroundColor: PBMCTheme.primaryColor,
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
