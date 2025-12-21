import 'package:cloud_firestore/cloud_firestore.dart';

/// Validates data consistency between caretakers and bookings
class CaretakerDataValidator {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Check if a caretaker exists for a given booking
  static Future<bool> caretakerExists(String caretakerId) async {
    try {
      // Check in approved caretakers
      final registeredDoc = await _db
          .collection('caretaker_registration')
          .doc(caretakerId)
          .get();

      if (registeredDoc.exists) {
        return true;
      }

      // Check in pending caretakers
      final pendingDoc = await _db
          .collection('caretaker_verification_pending')
          .doc(caretakerId)
          .get();

      return pendingDoc.exists;
    } catch (e) {
      print('❌ Error checking caretaker existence: $e');
      return false;
    }
  }

  /// Get caretaker details (checks both collections)
  static Future<Map<String, dynamic>?> getCaretakerDetails(
    String caretakerId,
  ) async {
    try {
      // Check registered caretakers first
      final registeredDoc = await _db
          .collection('caretaker_registration')
          .doc(caretakerId)
          .get();

      if (registeredDoc.exists) {
        return registeredDoc.data();
      }

      // Check pending caretakers
      final pendingDoc = await _db
          .collection('caretaker_verification_pending')
          .doc(caretakerId)
          .get();

      if (pendingDoc.exists) {
        return pendingDoc.data();
      }

      return null;
    } catch (e) {
      print('❌ Error fetching caretaker details: $e');
      return null;
    }
  }

  static Future<int> cleanupOrphanedBookings() async {
    try {
      int deletedCount = 0;

      final bookingsSnapshot = await _db.collection('caretaker_bookings').get();

      final batch = _db.batch();

      for (final doc in bookingsSnapshot.docs) {
        final caretakerId = doc['caretakerUid'] as String?;

        if (caretakerId != null) {
          final exists = await caretakerExists(caretakerId);

          if (!exists) {
            // Caretaker deleted but booking still exists - delete booking
            batch.delete(doc.reference);
            deletedCount++;
            print('🗑️ Cleanup: Deleting orphaned booking ${doc.id}');
          }
        }
      }

      await batch.commit();
      print('✅ Cleanup completed: Deleted $deletedCount orphaned bookings');

      return deletedCount;
    } catch (e) {
      print('❌ Error cleaning up orphaned bookings: $e');
      return 0;
    }
  }

  /// Validate a specific booking's caretaker exists
  static Future<bool> validateBooking(String bookingId) async {
    try {
      final bookingDoc = await _db
          .collection('caretaker_bookings')
          .doc(bookingId)
          .get();

      if (!bookingDoc.exists) {
        return false;
      }

      final caretakerId = bookingDoc['caretakerUid'] as String?;

      if (caretakerId == null) {
        return false;
      }

      return await caretakerExists(caretakerId);
    } catch (e) {
      print('❌ Error validating booking: $e');
      return false;
    }
  }

  /// Get all orphaned bookings (for admin review)
  static Future<List<QueryDocumentSnapshot>> getOrphanedBookings() async {
    try {
      final bookingsSnapshot = await _db.collection('caretaker_bookings').get();

      final orphaned = <QueryDocumentSnapshot>[];

      for (final doc in bookingsSnapshot.docs) {
        final caretakerId = doc['caretakerUid'] as String?;

        if (caretakerId != null) {
          final exists = await caretakerExists(caretakerId);

          if (!exists) {
            orphaned.add(doc);
          }
        }
      }

      return orphaned;
    } catch (e) {
      print('❌ Error fetching orphaned bookings: $e');
      return [];
    }
  }
}
