import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackModel {
  final String feedbackId;
  final String jobRequestId;
  final String motherUid;
  final String motherName;
  final String caretakerUid;
  final String caretakerName;
  final String feedbackType; // 'mother_to_caretaker' or 'caretaker_to_mother'
  final String fromUid; // Who gave feedback
  final String toUid; // Who received feedback
  final int rating; // 1-5
  final String? comment;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isVisible;
  final bool isEdited;

  FeedbackModel({
    required this.feedbackId,
    required this.jobRequestId,
    required this.motherUid,
    required this.motherName,
    required this.caretakerUid,
    required this.caretakerName,
    required this.feedbackType,
    required this.fromUid,
    required this.toUid,
    required this.rating,
    this.comment,
    required this.createdAt,
    this.updatedAt,
    this.isVisible = true,
    this.isEdited = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'feedbackId': feedbackId,
      'jobRequestId': jobRequestId,
      'motherUid': motherUid,
      'motherName': motherName,
      'caretakerUid': caretakerUid,
      'caretakerName': caretakerName,
      'feedbackType': feedbackType,
      'fromUid': fromUid,
      'toUid': toUid,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'isVisible': isVisible,
      'isEdited': isEdited,
    };
  }

  factory FeedbackModel.fromMap(Map<String, dynamic> map, String docId) {
    return FeedbackModel(
      feedbackId: docId,
      jobRequestId: map['jobRequestId'] ?? '',
      motherUid: map['motherUid'] ?? '',
      motherName: map['motherName'] ?? '',
      caretakerUid: map['caretakerUid'] ?? '',
      caretakerName: map['caretakerName'] ?? '',
      feedbackType: map['feedbackType'] ?? '',
      fromUid: map['fromUid'] ?? '',
      toUid: map['toUid'] ?? '',
      rating: map['rating'] ?? 0,
      comment: map['comment'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      isVisible: map['isVisible'] ?? true,
      isEdited: map['isEdited'] ?? false,
    );
  }
}







