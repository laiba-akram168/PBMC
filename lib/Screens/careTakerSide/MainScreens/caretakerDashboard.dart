import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/feedback_service.dart';
import 'package:pbmc/model/feedback_model.dart';
import 'caretakerCalender.dart';
import 'caretaker_chat_list.dart';
import 'caretakerRequest.dart';
import 'caretaker_my_services_screen.dart';
import '../caretaker_approval_status.dart';

class CaretakerDashboard extends StatefulWidget {
  const CaretakerDashboard({Key? key}) : super(key: key);

  @override
  State<CaretakerDashboard> createState() => _CaretakerDashboardState();
}

class _CaretakerDashboardState extends State<CaretakerDashboard>
    with TickerProviderStateMixin {
  // Caretaker Theme Colors
  final Color primaryColor = PBMCTheme.caretakerPrimary;
  final Color secondaryColor = PBMCTheme.caretakerSecondary;
  final Color accentColor = PBMCTheme.caretakerAccent;
  final Color successColor = PBMCTheme.successColor; // Success green
  final Color warningColor = PBMCTheme.warningColor; // Warning amber
  final Color backgroundColor = PBMCTheme.caretakerSecondary;
  final Color cardColor = PBMCTheme.caretakerCardSoft;
  final Color textColor = const Color(0xFF1A3A2E); // Dark text for light background
  final Color textSecondary = const Color(0xFF4A5A54); // Medium dark for labels

  final FeedbackService _feedbackService = FeedbackService();
  String _displayName = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadProfileName();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.2, 1.0, curve: Curves.easeOutBack),
          ),
        );

    _animationController.forward();
  }

  Future<void> _loadProfileName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc = await FirebaseFirestore.instance
          .collection('caretaker_registration')
          .doc(uid)
          .get();
      final data = doc.data();
      if (data != null) {
        final first = data['firstName'] ?? '';
        final last = data['lastName'] ?? '';
        setState(() {
          _displayName = ('$first $last').trim();
        });
      }
    } catch (_) {
      // ignore errors silently
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Caretaker Side Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: PBMCTheme.caretakerSideGradient,
            ),
          ),
          // Content
          CustomScrollView(
            slivers: [
              // Modern App Bar with Gradient
              SliverAppBar(
                expandedHeight: 140.h,
                floating: false,
                pinned: true,
                backgroundColor: primaryColor,
                automaticallyImplyLeading: false,
                iconTheme: const IconThemeData(color: Colors.white),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: PBMCTheme.caretakerCardGradient,
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 16.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Good ${_getGreeting()}!',
                                      style: TextStyle(
                                        color: textSecondary,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      _displayName.isNotEmpty
                                          ? _displayName
                                          : 'Caretaker',
                                      style: TextStyle(
                                        color: textColor,
                                        fontSize: 24.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Main Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ), // Reduced padding
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Welcome Card
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: _buildWelcomeCard(),
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Feedback Summary Section
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: _buildFeedbackSection(),
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Quick Actions
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: _buildQuickActionsSection(),
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Recent Activity
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: _buildRecentActivitySection(),
                        ),
                      ),

                      SizedBox(height: 60.h),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: PBMCTheme.caretakerCardGradient,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: PBMCTheme.caretakerPrimary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome Back!',
                      style: TextStyle(
                        color: PBMCTheme.caretakerTextSecondary,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Ready to help mothers today?',
                      style: TextStyle(
                        color: PBMCTheme.caretakerTextPrimary,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.caretakerTextPrimary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Iconsax.heart,
                  color: PBMCTheme.caretakerTextPrimary,
                  size: 28.sp,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            color: PBMCTheme.caretakerTextPrimary,
            fontSize: 18.sp, // Smaller font
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h), // Reduced spacing
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 8.h, // Further reduced spacing
          crossAxisSpacing: 8.w,
          childAspectRatio: 1.0, // More compact aspect ratio
          children: [
            _buildActionCard(
              'Add Service',
              Iconsax.calendar_1,
              primaryColor,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CalendarScreen()),
              ),
            ),
            _buildActionCard(
              'Job Requests',
              Iconsax.task_square,
              successColor,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CaretakerRequestsScreen()),
              ),
            ),
            _buildActionCard(
              'My Services',
              Iconsax.setting_2,
              accentColor,
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CaretakerMyServicesScreen(),
                ),
              ),
            ),
            _buildActionCard(
              'Chats',
              Iconsax.message,
              warningColor,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CaretakerChatListScreen()),
              ),
            ),
            _buildActionCard(
              'Status',
              Iconsax.verify,
              PBMCTheme.caretakerPrimary,
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CaretakerApprovalStatusScreen(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(12.w), // Further reduced padding
        decoration: BoxDecoration(
          color: PBMCTheme.caretakerCardLight,
          borderRadius: BorderRadius.circular(12.r), // Smaller radius
          boxShadow: [
            BoxShadow(
              color: PBMCTheme.caretakerPrimary.withOpacity(0.15),
              blurRadius: 8, // Reduced blur
              offset: const Offset(0, 2), // Reduced offset
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min, // Prevent overflow
          children: [
            Container(
              padding: EdgeInsets.all(8.w), // Further reduced padding
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8.r), // Smaller radius
              ),
              child: Icon(icon, color: color, size: 20.sp), // Smaller icon
            ),
            SizedBox(height: 6.h), // Reduced spacing
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp, // Smaller font
                fontWeight: FontWeight.w600,
                color: PBMCTheme.caretakerSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Tips',
          style: TextStyle(
            color: PBMCTheme.caretakerTextPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: PBMCTheme.caretakerCardLight,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: PBMCTheme.caretakerPrimary.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildTipItem(
                'Keep your profile updated to get more job requests',
                Iconsax.info_circle,
                primaryColor,
              ),
              SizedBox(height: 12.h),
              _buildTipItem(
                'Respond quickly to job requests for better ratings',
                Iconsax.star,
                warningColor,
              ),
              SizedBox(height: 12.h),
              _buildTipItem(
                'Maintain good communication with mothers',
                Iconsax.message,
                successColor,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTipItem(String tip, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(6.w),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6.r),
          ),
          child: Icon(icon, color: color, size: 16.sp),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            tip,
            style: TextStyle(
              color: PBMCTheme.caretakerSecondary,
              fontSize: 13.sp,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackSection() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'My Reviews',
              style: TextStyle(
                color: PBMCTheme.caretakerTextPrimary,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                gradient: PBMCTheme.caretakerCardGradient,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, color: warningColor, size: 14.sp),
                  SizedBox(width: 4.w),
                  FutureBuilder<Map<String, dynamic>>(
                    future: _feedbackService.getFeedbackSummary(
                      currentUser.uid,
                      'mother_to_caretaker',
                    ),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return Text(
                          '...',
                          style: TextStyle(
                            color: PBMCTheme.caretakerTextPrimary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }
                      final summary = snapshot.data!;
                      final avgRating = summary['averageRating'] as double;
                      return Text(
                        avgRating.toStringAsFixed(1),
                        style: TextStyle(
                          color: PBMCTheme.caretakerTextPrimary,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        StreamBuilder<QuerySnapshot>(
          stream: _feedbackService.getFeedbacksForUser(
            currentUser.uid,
            'mother_to_caretaker',
          ),
          builder: (context, snapshot) {
            // Debug logging
            print('📊 Feedback StreamBuilder Status:');
            print('   Connection: ${snapshot.connectionState}');
            print('   Has Data: ${snapshot.hasData}');
            print('   Has Error: ${snapshot.hasError}');
            if (snapshot.hasError) print('   Error: ${snapshot.error}');
            if (snapshot.hasData) {
              print('   Documents count: ${snapshot.data!.docs.length}');
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                height: 120.h,
                decoration: BoxDecoration(
                  color: PBMCTheme.caretakerCardLight,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Center(
                  child: CircularProgressIndicator(
                    color: primaryColor,
                    strokeWidth: 2,
                  ),
                ),
              );
            }

            if (snapshot.hasError) {
              print('❌ Error loading feedback: ${snapshot.error}');
              return Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.caretakerCardLight,
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: PBMCTheme.caretakerPrimary.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 40.sp,
                      color: Colors.red.withOpacity(0.7),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Error loading reviews',
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Please check console for details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary.withOpacity(0.7),
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.caretakerCardLight,
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: PBMCTheme.caretakerPrimary.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(
                      Iconsax.star,
                      size: 40.sp,
                      color: PBMCTheme.caretakerSecondary.withOpacity(0.3),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'No reviews yet',
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Complete jobs to get reviews from mothers',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary.withOpacity(0.7),
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              );
            }

            final feedbacks = snapshot.data!.docs
                .map(
                  (doc) => FeedbackModel.fromMap(
                    doc.data() as Map<String, dynamic>,
                    doc.id,
                  ),
                )
                .take(3)
                .toList();

            return Column(
              children: [
                ...feedbacks.map(
                  (feedback) => Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: _buildFeedbackCard(feedback),
                  ),
                ),
                if (snapshot.data!.docs.length > 3)
                  TextButton(
                    onPressed: () {
                      // TODO: Navigate to full feedback list
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('View all reviews feature coming soon'),
                        ),
                      );
                    },
                    child: Text(
                      'View All ${snapshot.data!.docs.length} Reviews',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.sp,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeedbackCard(FeedbackModel feedback) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: PBMCTheme.caretakerCardLight,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: PBMCTheme.caretakerPrimary.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: PBMCTheme.caretakerPrimary.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: primaryColor.withOpacity(0.15),
                child: Icon(Iconsax.user, size: 18.sp, color: primaryColor),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feedback.motherName,
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _formatDate(feedback.createdAt),
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary.withOpacity(0.6),
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStarRating(feedback.rating),
            ],
          ),
          if (feedback.comment != null && feedback.comment!.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: PBMCTheme.caretakerPrimary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                feedback.comment!,
                style: TextStyle(
                  color: PBMCTheme.caretakerSecondary.withOpacity(0.8),
                  fontSize: 12.sp,
                  height: 1.4,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStarRating(int rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < rating ? Icons.star : Icons.star_border,
          size: 14.sp,
          color: index < rating ? warningColor : Colors.grey.withOpacity(0.3),
        );
      }),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    }
  }
}
