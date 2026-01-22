import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/services/feedback_service.dart';
import '../../../constants/pbmc_theme.dart';
import '../../../model/feedback_model.dart';

class MotherFeedbackFormScreen extends StatefulWidget {
  final String jobRequestId;
  final String caretakerUid;
  final String caretakerName;
  final Map<String, dynamic> jobRequestData;

  const MotherFeedbackFormScreen({
    Key? key,
    required this.jobRequestId,
    required this.caretakerUid,
    required this.caretakerName,
    required this.jobRequestData,
  }) : super(key: key);

  @override
  State<MotherFeedbackFormScreen> createState() =>
      _MotherFeedbackFormScreenState();
}

class _MotherFeedbackFormScreenState extends State<MotherFeedbackFormScreen> {
  final FeedbackService _feedbackService = FeedbackService();
  final TextEditingController _commentController = TextEditingController();
  int _selectedRating = 0;
  bool _isSubmitting = false;
  FeedbackModel? _existingFeedback;

  @override
  void initState() {
    super.initState();
    _loadExistingFeedback();
  }

  Future<void> _loadExistingFeedback() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final existing = await _feedbackService.getExistingFeedback(
      jobRequestId: widget.jobRequestId,
      fromUid: currentUser.uid,
      feedbackType: 'mother_to_caretaker',
    );

    if (existing != null && mounted) {
      setState(() {
        _existingFeedback = existing;
        _selectedRating = existing.rating;
        _commentController.text = existing.comment ?? '';
      });
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('User not logged in');
      }

      // Get mother name from job data or fetch from profile
      String motherName = widget.jobRequestData['motherName'] ?? 'Mother';
      if (motherName == 'Mother' || motherName.isEmpty) {
        final motherDoc = await FirebaseFirestore.instance
            .collection('mother_registration')
            .doc(currentUser.uid)
            .get();
        if (motherDoc.exists) {
          motherName = motherDoc.data()?['name'] ?? 'Mother';
        }
      }

      final caretakerName = widget.caretakerName.isEmpty
          ? 'Caretaker'
          : widget.caretakerName;

      await _feedbackService.submitFeedback(
        jobRequestId: widget.jobRequestId,
        motherUid: currentUser.uid,
        motherName: motherName,
        caretakerUid: widget.caretakerUid,
        caretakerName: caretakerName,
        feedbackType: 'mother_to_caretaker',
        rating: _selectedRating,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
      );

      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Thank you for your feedback!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit feedback: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      appBar: AppBar(
        title: const Text(
          'Rate Caretaker',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF6F5792),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'How was ${widget.caretakerName.isEmpty ? "the caretaker" : widget.caretakerName}?',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your feedback helps us maintain quality service',
              style: TextStyle(fontSize: 14.sp, color: Colors.white70),
            ),
            SizedBox(height: 32.h),

            // Rating Section
            Text(
              'Rating *',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 16.h),
            _buildStarRating(),
            SizedBox(height: 32.h),

            // Comment Section
            Text(
              'Review (Optional)',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 16.h),
            TextField(
              controller: _commentController,
              maxLines: 5,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Share your experience...',
                hintStyle: TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withOpacity(0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: Colors.white24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(
                    color: PBMCTheme.secondaryColor,
                    width: 2,
                  ),
                ),
              ),
            ),
            SizedBox(height: 32.h),

            // Job Details (Reference)
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Job Details',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  _buildJobDetailRow(
                    Icons.calendar_today,
                    'Date',
                    widget.jobRequestData['createdAt'] != null
                        ? ((widget.jobRequestData['createdAt'] as Timestamp)
                              .toDate()
                              .toString()
                              .substring(0, 10))
                        : '-',
                  ),
                  SizedBox(height: 4.h),
                  _buildJobDetailRow(
                    Icons.access_time,
                    'Time',
                    '${widget.jobRequestData['fromTime'] ?? '-'} - ${widget.jobRequestData['toTime'] ?? '-'}',
                  ),
                  SizedBox(height: 4.h),
                  _buildJobDetailRow(
                    Icons.location_on,
                    'Location',
                    widget.jobRequestData['address'] ?? '-',
                  ),
                ],
              ),
            ),
            SizedBox(height: 32.h),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PBMCTheme.secondaryColor,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        height: 20.h,
                        width: 20.w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text(
                        _existingFeedback != null
                            ? 'Update Feedback'
                            : 'Submit Feedback',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStarRating() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        return GestureDetector(
          onTap: () {
            setState(() => _selectedRating = starIndex);
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: Icon(
              starIndex <= _selectedRating ? Icons.star : Icons.star_border,
              color: starIndex <= _selectedRating
                  ? Colors.amber
                  : Colors.white54,
              size: 48.sp,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildJobDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: PBMCTheme.secondaryColor, size: 16.sp),
        SizedBox(width: 8.w),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 14.sp,
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 14.sp, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
