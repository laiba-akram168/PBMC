import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pbmc/model/feedback_model.dart';

class FeedbackService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _feedbackCollection = 'feedback';

  String? get currentUserId => _auth.currentUser?.uid;

  // Check if feedback already exists for a job request
  Future<FeedbackModel?> getExistingFeedback({
    required String jobRequestId,
    required String fromUid,
    required String feedbackType,
  }) async {
    try {
      final query = await _firestore
          .collection(_feedbackCollection)
          .where('jobRequestId', isEqualTo: jobRequestId)
          .where('fromUid', isEqualTo: fromUid)
          .where('feedbackType', isEqualTo: feedbackType)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;

      return FeedbackModel.fromMap(
        query.docs.first.data(),
        query.docs.first.id,
      );
    } catch (e) {
      print('Error checking existing feedback: $e');
      return null;
    }
  }

  // Submit feedback
  Future<void> submitFeedback({
    required String jobRequestId,
    required String motherUid,
    required String motherName,
    required String caretakerUid,
    required String caretakerName,
    required String
    feedbackType, // 'mother_to_caretaker' or 'caretaker_to_mother'
    required int rating,
    String? comment,
  }) async {
    if (currentUserId == null) {
      throw Exception('User not logged in');
    }

    final fromUid = currentUserId!;
    final toUid = feedbackType == 'mother_to_caretaker'
        ? caretakerUid
        : motherUid;

    // Check if feedback already exists
    final existing = await getExistingFeedback(
      jobRequestId: jobRequestId,
      fromUid: fromUid,
      feedbackType: feedbackType,
    );

    final feedbackData = {
      'jobRequestId': jobRequestId,
      'motherUid': motherUid,
      'motherName': motherName,
      'caretakerUid': caretakerUid,
      'caretakerName': caretakerName,
      'feedbackType': feedbackType,
      'fromUid': fromUid,
      'toUid': toUid,
      'rating': rating,
      'comment': comment ?? '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': existing != null ? FieldValue.serverTimestamp() : null,
      'isVisible': true,
      'isEdited': existing != null,
    };

    if (existing != null) {
      // Update existing feedback
      await _firestore
          .collection(_feedbackCollection)
          .doc(existing.feedbackId)
          .update(feedbackData);
    } else {
      // Create new feedback
      await _firestore.collection(_feedbackCollection).add(feedbackData);
    }

    // Update feedback summary
    await _updateFeedbackSummary(toUid);
  }

  // Get all feedbacks for a user (received feedbacks)
  Stream<QuerySnapshot> getFeedbacksForUser(
    String userId,
    String feedbackType,
  ) {
    return _firestore
        .collection(_feedbackCollection)
        .where('toUid', isEqualTo: userId)
        .where('feedbackType', isEqualTo: feedbackType)
        .where('isVisible', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get feedback summary (average rating, total count)
  Future<Map<String, dynamic>> getFeedbackSummary(
    String userId,
    String feedbackType,
  ) async {
    try {
      final query = await _firestore
          .collection(_feedbackCollection)
          .where('toUid', isEqualTo: userId)
          .where('feedbackType', isEqualTo: feedbackType)
          .where('isVisible', isEqualTo: true)
          .get();

      if (query.docs.isEmpty) {
        return {
          'averageRating': 0.0,
          'totalFeedbacks': 0,
          'ratingBreakdown': {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
        };
      }

      double totalRating = 0;
      final breakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

      for (var doc in query.docs) {
        final rating = doc.data()['rating'] as int;
        totalRating += rating;
        breakdown[rating] = (breakdown[rating] ?? 0) + 1;
      }

      return {
        'averageRating': totalRating / query.docs.length,
        'totalFeedbacks': query.docs.length,
        'ratingBreakdown': breakdown,
      };
    } catch (e) {
      print('Error getting feedback summary: $e');
      return {
        'averageRating': 0.0,
        'totalFeedbacks': 0,
        'ratingBreakdown': {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
      };
    }
  }

  // Update feedback summary (can be called after each feedback submission)
  Future<void> _updateFeedbackSummary(String userId) async {
    // This can be enhanced with Cloud Functions later
    // For now, we calculate on-the-fly when needed
  }

  // Check if user can give feedback (within 30 days of job completion)
  Future<bool> canGiveFeedback(String jobRequestId) async {
    try {
      final jobDoc = await _firestore
          .collection('job_requests')
          .doc(jobRequestId)
          .get();
      if (!jobDoc.exists) return false;

      final data = jobDoc.data();
      final createdAt = (data?['createdAt'] as Timestamp?)?.toDate();

      if (createdAt == null) return true; // Allow if no date

      final daysSinceCreation = DateTime.now().difference(createdAt).inDays;
      return daysSinceCreation <= 30; // Within 30 days
    } catch (e) {
      print('Error checking feedback eligibility: $e');
      return true; // Allow by default if error
    }
  }
}
