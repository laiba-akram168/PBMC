import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  completed;

  String get displayName {
    switch (this) {
      case BookingStatus.pending:
        return 'Pending';
      case BookingStatus.accepted:
        return 'Accepted';
      case BookingStatus.rejected:
        return 'Rejected';
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.completed:
        return 'Completed';
    }
  }

  static BookingStatus fromString(String status) {
    return BookingStatus.values.firstWhere(
      (e) => e.name == status.toLowerCase(),
      orElse: () => BookingStatus.pending,
    );
  }
}

class ServiceSelection {
  final String serviceName;
  final double price;

  ServiceSelection({
    required this.serviceName,
    required this.price,
  });

  Map<String, dynamic> toMap() {
    return {
      'serviceName': serviceName,
      'price': price,
    };
  }

  factory ServiceSelection.fromMap(Map<String, dynamic> map) {
    return ServiceSelection(
      serviceName: map['serviceName'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
    );
  }
}

class BookingRequestModel {
  final String id;
  final String motherUid;
  final String motherName;
  final String caretakerUid;
  final String caretakerName;
  final String caretakerEmail;
  final String caretakerPhone;
  final List<ServiceSelection> services;
  final double totalAmount;
  final BookingStatus status;
  final String? cancellationReason;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? rejectedAt;
  final DateTime? cancelledAt;
  final DateTime? completedAt;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? durationDays;
  final int? durationHours;

  BookingRequestModel({
    required this.id,
    required this.motherUid,
    required this.motherName,
    required this.caretakerUid,
    required this.caretakerName,
    required this.caretakerEmail,
    required this.caretakerPhone,
    required this.services,
    required this.totalAmount,
    required this.status,
    this.cancellationReason,
    required this.createdAt,
    this.acceptedAt,
    this.rejectedAt,
    this.cancelledAt,
    this.completedAt,
    this.startDate,
    this.endDate,
    this.durationDays,
    this.durationHours,
  });

  // Convenience getters
  bool get isPending => status == BookingStatus.pending;
  bool get isAccepted => status == BookingStatus.accepted;
  bool get isRejected => status == BookingStatus.rejected;
  bool get isCancelled => status == BookingStatus.cancelled;
  bool get isCompleted => status == BookingStatus.completed;
  bool get canCancel => isPending || isAccepted;
  bool get canChat => isAccepted;
  bool get canCall => isAccepted;
  bool get canFeedback => isAccepted || isCompleted;

  Map<String, dynamic> toMap() {
    return {
      'motherUid': motherUid,
      'motherName': motherName,
      'caretakerUid': caretakerUid,
      'caretakerName': caretakerName,
      'caretakerEmail': caretakerEmail,
      'caretakerPhone': caretakerPhone,
      'services': services.map((s) => s.toMap()).toList(),
      'totalAmount': totalAmount,
      'status': status.name,
      'cancellationReason': cancellationReason,
      'createdAt': Timestamp.fromDate(createdAt),
      'acceptedAt': acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'rejectedAt': rejectedAt != null ? Timestamp.fromDate(rejectedAt!) : null,
      'cancelledAt': cancelledAt != null ? Timestamp.fromDate(cancelledAt!) : null,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'durationDays': durationDays,
      'durationHours': durationHours,
    };
  }

  factory BookingRequestModel.fromMap(Map<String, dynamic> map, String docId) {
    // Parse services list
    final servicesList = (map['services'] as List?)?.map((s) {
      if (s is String) {
        // Legacy format: just service name
        return ServiceSelection(serviceName: s, price: 0);
      } else if (s is Map<String, dynamic>) {
        return ServiceSelection.fromMap(s);
      }
      return ServiceSelection(serviceName: '', price: 0);
    }).toList() ?? [];

    return BookingRequestModel(
      id: docId,
      motherUid: map['motherUid'] ?? '',
      motherName: map['motherName'] ?? '',
      caretakerUid: map['caretakerUid'] ?? '',
      caretakerName: map['caretakerName'] ?? '',
      caretakerEmail: map['caretakerEmail'] ?? '',
      caretakerPhone: map['caretakerPhone'] ?? '',
      services: servicesList,
      totalAmount: (map['totalAmount'] ?? 0).toDouble(),
      status: BookingStatus.fromString(map['status'] ?? 'pending'),
      cancellationReason: map['cancellationReason'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      acceptedAt: (map['acceptedAt'] as Timestamp?)?.toDate(),
      rejectedAt: (map['rejectedAt'] as Timestamp?)?.toDate(),
      cancelledAt: (map['cancelledAt'] as Timestamp?)?.toDate(),
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
      startDate: (map['startDate'] as Timestamp?)?.toDate(),
      endDate: (map['endDate'] as Timestamp?)?.toDate(),
      durationDays: map['durationDays'] as int?,
      durationHours: map['durationHours'] as int?,
    );
  }

  BookingRequestModel copyWith({
    BookingStatus? status,
    String? cancellationReason,
    DateTime? acceptedAt,
    DateTime? rejectedAt,
    DateTime? cancelledAt,
    DateTime? completedAt,
    DateTime? startDate,
    DateTime? endDate,
    int? durationDays,
    int? durationHours,
  }) {
    return BookingRequestModel(
      id: this.id,
      motherUid: this.motherUid,
      motherName: this.motherName,
      caretakerUid: this.caretakerUid,
      caretakerName: this.caretakerName,
      caretakerEmail: this.caretakerEmail,
      caretakerPhone: this.caretakerPhone,
      services: this.services,
      totalAmount: this.totalAmount,
      status: status ?? this.status,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      createdAt: this.createdAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      completedAt: completedAt ?? this.completedAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      durationDays: durationDays ?? this.durationDays,
      durationHours: durationHours ?? this.durationHours,
    );
  }
}
