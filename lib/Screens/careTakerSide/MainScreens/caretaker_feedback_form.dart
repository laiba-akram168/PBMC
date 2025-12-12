import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/model/feedback_model.dart';
import 'package:pbmc/services/feedback_service.dart';
import '../../../constants/pbmc_theme.dart';

class CaretakerFeedbackFormScreen extends StatefulWidget {
  final String jobRequestId;
  final String motherUid;
  final String motherName;
  final Map<String, dynamic> jobRequestData;

  const CaretakerFeedbackFormScreen({
    Key? key,
    required this.jobRequestId,
    required this.motherUid,
    required this.motherName,
    required this.jobRequestData,
  }) : super(key: key);

  @override
  State<CaretakerFeedbackFormScreen> createState() =>
      _CaretakerFeedbackFormScreenState();
}

class _CaretakerFeedbackFormScreenState
    extends State<CaretakerFeedbackFormScreen> {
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
      feedbackType: 'caretaker_to_mother',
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

      // Get caretaker name
      String caretakerName = '';
      try {
        final caretakerDoc = await FirebaseFirestore.instance
            .collection('caretaker_registration')
            .doc(currentUser.uid)
            .get();
        if (caretakerDoc.exists) {
          final data = caretakerDoc.data();
          final first = (data?['firstName'] ?? '').toString();
          final last = (data?['lastName'] ?? '').toString();
          caretakerName = (first + ' ' + last).trim();
        }
      } catch (e) {
        print('Error fetching caretaker name: $e');
      }

      final motherName = widget.motherName.isEmpty
          ? 'Mother'
          : widget.motherName;

      await _feedbackService.submitFeedback(
        jobRequestId: widget.jobRequestId,
        motherUid: widget.motherUid,
        motherName: motherName,
        caretakerUid: currentUser.uid,
        caretakerName: caretakerName.isEmpty ? 'Caretaker' : caretakerName,
        feedbackType: 'caretaker_to_mother',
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
      backgroundColor: const Color(0xFF452B53),
      appBar: AppBar(
        title: const Text('Rate Mother', style: TextStyle(color: Colors.white)),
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
              'How was ${widget.motherName.isEmpty ? "the mother" : widget.motherName}?',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your feedback helps improve our platform',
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
