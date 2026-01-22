import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'package:pbmc/services/feedback_service.dart';
import 'package:pbmc/model/feedback_model.dart';

class CaretakerAllReviewsScreen extends StatefulWidget {
  const CaretakerAllReviewsScreen({Key? key}) : super(key: key);

  @override
  State<CaretakerAllReviewsScreen> createState() =>
      _CaretakerAllReviewsScreenState();
}

class _CaretakerAllReviewsScreenState extends State<CaretakerAllReviewsScreen> {
  final FeedbackService _feedbackService = FeedbackService();
  final Color primaryColor = PBMCTheme.caretakerPrimary;
  final Color warningColor = PBMCTheme.warningColor;

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: PBMCTheme.caretakerCardSoft,
        appBar: _buildAppBar(),
        body: const Center(
          child: Text('Please log in to view reviews'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: PBMCTheme.caretakerCardSoft,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Summary Section
          _buildSummarySection(currentUser.uid),
          // Reviews List
          Expanded(
            child: _buildReviewsList(currentUser.uid),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: primaryColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'All Reviews',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true,
    );
  }

  Widget _buildSummarySection(String userId) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _feedbackService.getFeedbackSummary(userId, 'mother_to_caretaker'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            padding: EdgeInsets.all(20.w),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final summary = snapshot.data!;
        final averageRating = summary['averageRating'] as double;
        final totalFeedbacks = summary['totalFeedbacks'] as int;
        final breakdown = summary['ratingBreakdown'] as Map<int, int>;

        return Container(
          margin: EdgeInsets.all(16.w),
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  // Average Rating
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        Text(
                          averageRating.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 48.sp,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            return Icon(
                              index < averageRating.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 20.sp,
                              color: warningColor,
                            );
                          }),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '$totalFeedbacks ${totalFeedbacks == 1 ? 'review' : 'reviews'}',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: PBMCTheme.caretakerSecondary.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20.w),
                  // Rating Breakdown
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [5, 4, 3, 2, 1].map((star) {
                        final count = breakdown[star] ?? 0;
                        final percentage =
                            totalFeedbacks > 0 ? count / totalFeedbacks : 0.0;
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 2.h),
                          child: Row(
                            children: [
                              Text(
                                '$star',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: PBMCTheme.caretakerSecondary,
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Icon(Icons.star, size: 12.sp, color: warningColor),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4.r),
                                  child: LinearProgressIndicator(
                                    value: percentage,
                                    backgroundColor: Colors.grey.withOpacity(0.2),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      primaryColor,
                                    ),
                                    minHeight: 8.h,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: PBMCTheme.caretakerSecondary.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReviewsList(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _feedbackService.getFeedbacksForUser(userId, 'mother_to_caretaker'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48.sp,
                  color: Colors.red.withOpacity(0.7),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Error loading reviews',
                  style: TextStyle(
                    fontSize: 16.sp,
                    color: PBMCTheme.caretakerSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Iconsax.star,
                  size: 64.sp,
                  color: PBMCTheme.caretakerSecondary.withOpacity(0.3),
                ),
                SizedBox(height: 16.h),
                Text(
                  'No reviews yet',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: PBMCTheme.caretakerSecondary,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Complete jobs to get reviews from mothers',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: PBMCTheme.caretakerSecondary.withOpacity(0.7),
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
            .toList();

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          itemCount: feedbacks.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _buildFeedbackCard(feedbacks[index]),
            );
          },
        );
      },
    );
  }

  Widget _buildFeedbackCard(FeedbackModel feedback) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: primaryColor.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.08),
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
                radius: 22.r,
                backgroundColor: primaryColor.withOpacity(0.15),
                child: Icon(Iconsax.user, size: 22.sp, color: primaryColor),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feedback.motherName,
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _formatDate(feedback.createdAt),
                      style: TextStyle(
                        color: PBMCTheme.caretakerSecondary.withOpacity(0.6),
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStarRating(feedback.rating),
            ],
          ),
          if (feedback.comment != null && feedback.comment!.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                feedback.comment!,
                style: TextStyle(
                  color: PBMCTheme.caretakerSecondary.withOpacity(0.8),
                  fontSize: 14.sp,
                  height: 1.5,
                ),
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
          size: 18.sp,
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
