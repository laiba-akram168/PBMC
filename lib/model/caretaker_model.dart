import 'package:cloud_firestore/cloud_firestore.dart';

class CaretakerModel {
  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? profileUrl;
  final String? location;
  final int experience;
  final double rating;
  final String? description;
  final Map<String, String>? availability;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isApproved;
  final bool isActive;

  CaretakerModel({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.profileUrl,
    this.location,
    this.experience = 0,
    this.rating = 0.0,
    this.description,
    this.availability,
    required this.createdAt,
    this.updatedAt,
    this.isApproved = false,
    this.isActive = true,
  });

  String get fullName => '$firstName $lastName'.trim();

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phone': phone,
      'profile_url': profileUrl,
      'location': location,
      'experience': experience,
      'rating': rating,
      'description': description,
      'availability': availability,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'isApproved': isApproved,
      'isActive': isActive,
      'userType': 'caretaker', // Add for compatibility with existing data
    };
  }

  factory CaretakerModel.fromMap(Map<String, dynamic> map, String docId) {
    return CaretakerModel(
      uid: docId,
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      profileUrl: map['profile_url'],
      location: map['location'],
      experience: map['experience'] ?? 0,
      rating: (map['rating'] ?? 0).toDouble(),
      description: map['description'],
      availability: map['availability'] != null
          ? Map<String, String>.from(map['availability'])
          : null,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      isApproved: map['isApproved'] ?? true, // Default true for existing records
      isActive: map['isActive'] ?? true,
    );
  }

  CaretakerModel copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? profileUrl,
    String? location,
    int? experience,
    double? rating,
    String? description,
    Map<String, String>? availability,
    DateTime? updatedAt,
    bool? isApproved,
    bool? isActive,
  }) {
    return CaretakerModel(
      uid: this.uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      profileUrl: profileUrl ?? this.profileUrl,
      location: location ?? this.location,
      experience: experience ?? this.experience,
      rating: rating ?? this.rating,
      description: description ?? this.description,
      availability: availability ?? this.availability,
      createdAt: this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isApproved: isApproved ?? this.isApproved,
      isActive: isActive ?? this.isActive,
    );
  }
}
