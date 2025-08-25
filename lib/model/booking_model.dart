import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorLite {
  final String id;
  final String name;
  final String imageUrl;
  final num fee;
  final String? specialty;
  DoctorLite({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.fee,
    this.specialty,
  });
}

class SlotLite {
  final String id;
  final DateTime start;
  final DateTime end;
  SlotLite({required this.id, required this.start, required this.end});
}

class TherapyRequestModel {
  final String id;
  final String doctorId;
  final String doctorName;
  final String doctorImage;
  final num fee;
  final String motherId;
  final DateTime start;
  final DateTime end;
  final String status; // pending, approved, rejected, paid, cancelled
  final String availabilitySlotId;
  final String method; // video | audio | in_person
  final String? message;
  final String? prescriptionUrl;

  TherapyRequestModel({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.doctorImage,
    required this.fee,
    required this.motherId,
    required this.start,
    required this.end,
    required this.status,
    required this.availabilitySlotId,
    required this.method,
    this.message,
    this.prescriptionUrl,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'doctorId': doctorId,
    'doctorName': doctorName,
    'doctorImage': doctorImage,
    'fee': fee,
    'motherId': motherId,
    'start': Timestamp.fromDate(start),
    'end': Timestamp.fromDate(end),
    'status': status,
    'availabilitySlotId': availabilitySlotId,
    'method': method,
    'message': message,
    'prescriptionUrl': prescriptionUrl,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
