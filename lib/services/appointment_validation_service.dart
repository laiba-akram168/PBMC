import 'package:cloud_firestore/cloud_firestore.dart';

/// Service for validating appointment bookings to prevent double-booking
class AppointmentValidationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Validates if an appointment can be booked
  /// Returns null if valid, or an error message if validation fails
  static Future<String?> validateAppointmentBooking({
    required String motherId,
    required String doctorId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    try {
      // Check 1: Verify mother doesn't have conflicting appointment
      final motherConflict = await _checkMotherConflict(
        motherId: motherId,
        startTime: startTime,
        endTime: endTime,
      );

      if (motherConflict != null) {
        return motherConflict;
      }

      // Check 2: Verify doctor doesn't have conflicting appointment
      final doctorConflict = await _checkDoctorConflict(
        doctorId: doctorId,
        startTime: startTime,
        endTime: endTime,
      );

      if (doctorConflict != null) {
        return doctorConflict;
      }

      // All checks passed
      return null;
    } catch (e) {
      return 'Error validating appointment: ${e.toString()}';
    }
  }

  /// Check if mother has any conflicting appointments
  static Future<String?> _checkMotherConflict({
    required String motherId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final startTimestamp = Timestamp.fromDate(startTime);
    final endTimestamp = Timestamp.fromDate(endTime);

    // Query appointments for this mother that overlap with the requested time
    final query = await _db
        .collection('appointments')
        .where('motherId', isEqualTo: motherId)
        .where('status', whereIn: [
          'awaiting_payment',
          'paid',
          'confirmed',
          'scheduled',
          'in_progress'
        ])
        .get();

    for (var doc in query.docs) {
      final data = doc.data();
      final existingStart = (data['startAt'] as Timestamp?)?.toDate();
      final existingEnd = (data['endAt'] as Timestamp?)?.toDate();

      if (existingStart == null || existingEnd == null) continue;

      // Check if times overlap
      if (_timesOverlap(startTime, endTime, existingStart, existingEnd)) {
        final doctorName = data['doctorName'] ?? 'a doctor';
        final slotLabel = data['slotLabel'] ?? 'this time';
        return 'You already have an appointment with $doctorName at $slotLabel. '
            'Please choose a different time slot.';
      }
    }

    return null; // No conflict
  }

  /// Check if doctor has any conflicting appointments
  static Future<String?> _checkDoctorConflict({
    required String doctorId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final startTimestamp = Timestamp.fromDate(startTime);
    final endTimestamp = Timestamp.fromDate(endTime);

    // Query appointments for this doctor that overlap with the requested time
    final query = await _db
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('status', whereIn: [
          'awaiting_payment',
          'paid',
          'confirmed',
          'scheduled',
          'in_progress'
        ])
        .get();

    for (var doc in query.docs) {
      final data = doc.data();
      final existingStart = (data['startAt'] as Timestamp?)?.toDate();
      final existingEnd = (data['endAt'] as Timestamp?)?.toDate();

      if (existingStart == null || existingEnd == null) continue;

      // Check if times overlap
      if (_timesOverlap(startTime, endTime, existingStart, existingEnd)) {
        final doctorName = data['doctorName'] ?? 'This doctor';
        return '$doctorName is already booked for this time slot. '
            'Please select a different time.';
      }
    }

    return null; // No conflict
  }

  /// Helper method to check if two time ranges overlap
  static bool _timesOverlap(
    DateTime start1,
    DateTime end1,
    DateTime start2,
    DateTime end2,
  ) {
    // Two time ranges overlap if:
    // - start1 is before end2 AND end1 is after start2
    return start1.isBefore(end2) && end1.isAfter(start2);
  }

  /// Quick validation for display purposes (checks without error messages)
  static Future<bool> isSlotAvailable({
    required String motherId,
    required String doctorId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final result = await validateAppointmentBooking(
      motherId: motherId,
      doctorId: doctorId,
      startTime: startTime,
      endTime: endTime,
    );
    return result == null; // True if no error
  }
}
