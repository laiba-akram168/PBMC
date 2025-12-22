import 'package:cloud_firestore/cloud_firestore.dart';

class CaretakerServiceModel {
  final String id;
  final String caretakerId;
  final String serviceName;
  final double price;
  final String description;
  final DateTime createdAt;

  CaretakerServiceModel({
    required this.id,
    required this.caretakerId,
    required this.serviceName,
    required this.price,
    required this.description,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'caretakerId': caretakerId,
      'serviceName': serviceName,
      'price': price,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory CaretakerServiceModel.fromMap(Map<String, dynamic> map, String docId) {
    return CaretakerServiceModel(
      id: docId,
      caretakerId: map['caretakerId'] ?? '',
      serviceName: map['serviceName'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      description: map['description'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
