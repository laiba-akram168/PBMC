import 'package:cloud_firestore/cloud_firestore.dart';

class CaretakerServiceModel {
  final String id;
  final String caretakerId;
  final String serviceName;
  final double amountPerDay;
  final double amountPerMonth;
  final String description;
  final DateTime createdAt;

  CaretakerServiceModel({
    required this.id,
    required this.caretakerId,
    required this.serviceName,
    required this.amountPerDay,
    required this.amountPerMonth,
    required this.description,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'caretakerId': caretakerId,
      'serviceName': serviceName,
      'amountPerDay': amountPerDay,
      'amountPerMonth': amountPerMonth,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory CaretakerServiceModel.fromMap(Map<String, dynamic> map, String docId) {
    // Backward compatibility: if old 'price' field exists, use it for both
    final hasOldPrice = map.containsKey('price') && !map.containsKey('amountPerDay');
    final oldPrice = hasOldPrice ? (map['price'] ?? 0).toDouble() : 0.0;

    return CaretakerServiceModel(
      id: docId,
      caretakerId: map['caretakerId'] ?? '',
      serviceName: map['serviceName'] ?? '',
      amountPerDay: hasOldPrice
          ? oldPrice
          : (map['amountPerDay'] is String
              ? double.tryParse(map['amountPerDay']) ?? 0.0
              : (map['amountPerDay'] ?? 0).toDouble()),
      amountPerMonth: hasOldPrice
          ? oldPrice * 25
          : (map['amountPerMonth'] is String
              ? double.tryParse(map['amountPerMonth']) ?? 0.0
              : (map['amountPerMonth'] ?? 0).toDouble()),
      description: map['description'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
