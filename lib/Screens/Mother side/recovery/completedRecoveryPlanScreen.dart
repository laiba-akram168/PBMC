import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/Screens/Mother%20side/recovery/planRevision.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/animation.dart';
import 'package:shimmer/shimmer.dart';
import 'Feedback/Doctor_Feedback.dart';

class CompletedRecoveryPlansScreen extends StatefulWidget {
  const CompletedRecoveryPlansScreen({super.key});

  @override
  State<CompletedRecoveryPlansScreen> createState() =>
      _CompletedRecoveryPlansScreenState();
}

class _CompletedRecoveryPlansScreenState
    extends State<CompletedRecoveryPlansScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _plans = [];
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  bool _ratingPromptShown = false;

  @override
  void initState() {
    super.initState();
    _loadCompletedPlans();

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

    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _animationController.forward(),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadCompletedPlans() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('purchased_plans')
          .where('motherId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'completed')
          .get();

      final List<Map<String, dynamic>> finalPlans = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final planId = data['planId'];

        final recoverySnap = await FirebaseFirestore.instance
            .collection('recovery_plans')
            .doc(planId)
            .get();
        final recoveryData = recoverySnap.data();

        finalPlans.add({
          ...data, // includes completedDate, etc.
          'id': doc.id,
          'durationWeeks': recoveryData?['durationWeeks'] ?? 'N/A',
          'planTitle': recoveryData?['planTitle'] ?? 'Untitled Plan',
          'fileUrl': recoveryData?['fileUrl'] ?? '',
          'nutritionistName': recoveryData?['doctorName'] ?? '',
          'nutritionistId':
              data['nutritionistId'] ?? recoveryData?['doctorId'] ?? '',
          'planDescription':
              recoveryData?['planDescription'] ?? data['planDescription'] ?? '',
        });
      }

      // Sort newest completed first (if field exists)
      finalPlans.sort((a, b) {
        final ta = a['completedDate'];
        final tb = b['completedDate'];
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1;
        if (tb == null) return -1;
        return (tb as Timestamp).compareTo(ta as Timestamp);
      });

      if (!mounted) return;
      setState(() {
        _plans = finalPlans;
        _isLoading = false;
      });

      // Show centered prompt to rate the most recent doctor
      if (_plans.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 250));
        _showCenterRatingSnackBarForDoctor(
          doctorId: _plans.first['nutritionistId'] ?? '',
          doctorName:
              (_plans.first['nutritionistName'] as String?)
                      ?.trim()
                      .isNotEmpty ==
                  true
              ? _plans.first['nutritionistName']
              : 'Your nutritionist',
        );
      }
    } catch (e) {
      debugPrint("Error loading completed plans: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Cannot open plan file"),
          backgroundColor: PBMCTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _goToRevision(String planId, String nutritionistId) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            MotherPlanRevisionScreen(
              nutritionistId: nutritionistId,
              planId: planId,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
      ),
    );
  }

  void _openDoctorFeedback({
    required String doctorId,
    required String doctorName,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DoctorFeedbackSubmitScreen(
          doctorId: doctorId,
          doctorName: doctorName,
        ),
      ),
    );
  }

  void _showCenterRatingSnackBarForDoctor({
    required String doctorId,
    required String doctorName,
  }) {
    if (_ratingPromptShown || !mounted || doctorId.isEmpty) return;
    _ratingPromptShown = true;

    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 400;

    final snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.only(bottom: size.height * 0.4, left: 16, right: 16),
      elevation: 6,
      backgroundColor: PBMCTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: PBMCTheme.primaryColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      duration: const Duration(seconds: 8),
      content: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with doctor icon and name
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: PBMCTheme.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.medical_services,
                    size: 24,
                    color: PBMCTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Rate your experience with Dr. $doctorName',
                    style: TextStyle(
                      color: PBMCTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallScreen ? 16 : 18,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Star rating preview
            Center(
              child: RatingBarIndicator(
                rating: 0,
                itemCount: 5,
                itemSize: 28,
                itemBuilder: (context, _) =>
                    Icon(Icons.star_rounded, color: PBMCTheme.primaryColor),
              ),
            ),
            const SizedBox(height: 20),
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        ScaffoldMessenger.of(context).hideCurrentSnackBar(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(
                        color: PBMCTheme.primaryColor,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Maybe later',
                      style: TextStyle(
                        color: PBMCTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      _openDoctorFeedback(
                        doctorId: doctorId,
                        doctorName: doctorName,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PBMCTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
                      shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
                    ),
                    child: const Text(
                      'Rate now',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    Future.microtask(
      () => ScaffoldMessenger.of(context).showSnackBar(snackBar),
    );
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
            child: const SizedBox(height: 180),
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
            Icons.assignment_turned_in,
            size: 80,
            color: PBMCTheme.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            "No Completed Plans Yet",
            style: TextStyle(
              fontSize: 18,
              color: PBMCTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Your completed recovery plans will appear here",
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
          'Completed Plans',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: PBMCTheme.cardColor,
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
                    : _plans.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadCompletedPlans,
                        backgroundColor: PBMCTheme.cardColor,
                        color: PBMCTheme.primaryColor,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _plans.length,
                          itemBuilder: (context, index) {
                            final plan = _plans[index];
                            final completedDate = plan['completedDate'] != null
                                ? DateFormat.yMMMd().format(
                                    plan['completedDate'].toDate(),
                                  )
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
                              child: _buildPlanCard(plan, completedDate, index),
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

  Widget _buildPlanCard(
    Map<String, dynamic> plan,
    String completedDate,
    int index,
  ) {
    return Card(
      elevation: 4,
      margin: EdgeInsets.only(bottom: 16, top: index == 0 ? 0 : 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: PBMCTheme.cardColor.withOpacity(0.9),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openFile(plan['fileUrl']),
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
                      color: PBMCTheme.successColor.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle,
                      color: PBMCTheme.successColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan['planTitle'] ?? 'Untitled Plan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'By ${plan['nutritionistName'] ?? 'Unknown Nutritionist'}',
                          style: TextStyle(color: PBMCTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                (plan['planDescription'] as String?)?.trim().isNotEmpty == true
                    ? plan['planDescription']
                    : 'No description available',
                style: TextStyle(color: PBMCTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Completed',
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        completedDate,
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Duration',
                        style: TextStyle(
                          color: PBMCTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${plan['durationWeeks'] ?? 'N/A'} weeks',
                        style: TextStyle(
                          color: PBMCTheme.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openFile(plan['fileUrl']),
                      icon: Icon(
                        Icons.file_open,
                        color: PBMCTheme.primaryColor,
                      ),
                      label: Text(
                        "View Plan",
                        style: TextStyle(color: PBMCTheme.primaryColor),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: PBMCTheme.primaryColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _goToRevision(plan['id'], plan['nutritionistId']),
                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text(
                        "Revise",
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PBMCTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        shadowColor: PBMCTheme.primaryColor.withOpacity(0.3),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
