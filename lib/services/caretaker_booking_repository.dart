import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/booking_request_model.dart';
import '../model/caretaker_model.dart';
import '../model/caretaker_service_model.dart';

class CaretakerBookingRepository {
  /// Get all services from the services collection
  Future<List<CaretakerServiceModel>> getAllServices() async {
    try {
      final snapshot = await _firestore.collection(_servicesCollection).get();
      return snapshot.docs
          .map((doc) => CaretakerServiceModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting all services: $e');
      return [];
    }
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections
  static const String _caretakersCollection = 'caretaker_registration';
  static const String _bookingsCollection = 'caretaker_bookings';
  static const String _servicesCollection = 'services';
  static const String _chatsCollection = 'chats';
  static const String _notificationsCollection = 'notifications';

  // ==================== CARETAKER QUERIES ====================

  /// Get caretaker by UID
  Future<CaretakerModel?> getCaretaker(String uid) async {
    try {
      final doc = await _firestore
          .collection(_caretakersCollection)
          .doc(uid)
          .get();
      if (!doc.exists) return null;
      return CaretakerModel.fromMap(doc.data()!, doc.id);
    } catch (e) {
      print('Error getting caretaker: $e');
      return null;
    }
  }

  /// Stream of all approved caretakers
  Stream<List<CaretakerModel>> streamCaretakers() {
    return _firestore
        .collection(_caretakersCollection)
        .where('userType', isEqualTo: 'caretaker')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => CaretakerModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  /// Get services for a caretaker
  Future<List<CaretakerServiceModel>> getCaretakerServices(
    String caretakerUid,
  ) async {
    try {
      final snapshot = await _firestore
          .collection(_servicesCollection)
          .where('caretakerUid', isEqualTo: caretakerUid)
          .get();

      return snapshot.docs
          .map((doc) => CaretakerServiceModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting services: $e');
      return [];
    }
  }

  // ==================== BOOKING MUTATIONS ====================

  /// Create a new booking request (TRANSACTION-BASED)
  Future<String?> createBookingRequest({
    required String motherUid,
    required String motherName,
    required CaretakerModel caretaker,
    required List<ServiceSelection> services,
    required double totalAmount,
    DateTime? startDate,
    DateTime? endDate,
    int? durationDays,
    int? durationHours,
  }) async {
    try {
      // Check for existing active booking
      final existingBooking = await _firestore
          .collection(_bookingsCollection)
          .where('motherUid', isEqualTo: motherUid)
          .where('caretakerUid', isEqualTo: caretaker.uid)
          .where('status', whereIn: ['pending', 'accepted'])
          .get();

      if (existingBooking.docs.isNotEmpty) {
        throw Exception(
          'You already have an active booking with this caretaker',
        );
      }

      // Create booking in SINGLE collection (no dual sync needed!)
      final booking = BookingRequestModel(
        id: '', // Will be set by Firestore
        motherUid: motherUid,
        motherName: motherName,
        caretakerUid: caretaker.uid,
        caretakerName: caretaker.fullName,
        caretakerEmail: caretaker.email,
        caretakerPhone: caretaker.phone,
        services: services,
        totalAmount: totalAmount,
        status: BookingStatus.pending,
        createdAt: DateTime.now(),
        startDate: startDate,
        endDate: endDate,
        durationDays: durationDays,
        durationHours: durationHours,
      );

      final docRef = await _firestore
          .collection(_bookingsCollection)
          .add(booking.toMap());

      // Send notification to caretaker
      await _sendNotification(
        toUser: caretaker.uid,
        title: 'New Booking Request',
        body: '$motherName has requested your services',
        type: 'booking_request',
        relatedId: docRef.id,
      );

      return docRef.id;
    } catch (e) {
      print('Error creating booking: $e');
      rethrow;
    }
  }

  /// Accept a booking request (TRANSACTION-BASED)
  Future<void> acceptBookingRequest(String bookingId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        // ALL READS MUST HAPPEN BEFORE ANY WRITES
        final bookingRef = _firestore
            .collection(_bookingsCollection)
            .doc(bookingId);
        final bookingDoc = await transaction.get(bookingRef);

        if (!bookingDoc.exists) {
          throw Exception('Booking not found');
        }

        final booking = BookingRequestModel.fromMap(
          bookingDoc.data()!,
          bookingDoc.id,
        );

        if (booking.status != BookingStatus.pending) {
          throw Exception('Booking is not pending');
        }

        // Read chat document BEFORE any writes
        final chatId = _generateChatId(booking.motherUid, booking.caretakerUid);
        final chatRef = _firestore.collection(_chatsCollection).doc(chatId);
        final chatDoc = await transaction.get(chatRef);

        // NOW DO ALL WRITES
        // Update booking status
        transaction.update(bookingRef, {
          'status': BookingStatus.accepted.name,
          'acceptedAt': FieldValue.serverTimestamp(),
        });

        // Create or enable chat
        if (!chatDoc.exists) {
          transaction.set(chatRef, {
            'motherUid': booking.motherUid,
            'caretakerUid': booking.caretakerUid,
            'participants': [booking.motherUid, booking.caretakerUid],
            'motherName': booking.motherName,
            'caretakerName': booking.caretakerName,
            'createdAt': FieldValue.serverTimestamp(),
            'lastMessage': '',
            'lastTimestamp': FieldValue.serverTimestamp(),
            'enabled': true,
          });
        } else {
          transaction.update(chatRef, {'enabled': true});
        }
      });

      // Send notification to mother (outside transaction)
      final bookingDoc = await _firestore
          .collection(_bookingsCollection)
          .doc(bookingId)
          .get();
      final booking = BookingRequestModel.fromMap(
        bookingDoc.data()!,
        bookingDoc.id,
      );

      await _sendNotification(
        toUser: booking.motherUid,
        title: 'Booking Accepted',
        body: '${booking.caretakerName} has accepted your booking request',
        type: 'booking_accepted',
        relatedId: bookingId,
      );
    } catch (e) {
      print('Error accepting booking: $e');
      rethrow;
    }
  }

  /// Reject a booking request (TRANSACTION-BASED)
  Future<void> rejectBookingRequest(String bookingId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final bookingRef = _firestore
            .collection(_bookingsCollection)
            .doc(bookingId);
        final bookingDoc = await transaction.get(bookingRef);

        if (!bookingDoc.exists) {
          throw Exception('Booking not found');
        }

        final booking = BookingRequestModel.fromMap(
          bookingDoc.data()!,
          bookingDoc.id,
        );

        if (booking.status != BookingStatus.pending) {
          throw Exception('Booking is not pending');
        }

        transaction.update(bookingRef, {
          'status': BookingStatus.rejected.name,
          'rejectedAt': FieldValue.serverTimestamp(),
        });
      });

      // Send notification to mother
      final bookingDoc = await _firestore
          .collection(_bookingsCollection)
          .doc(bookingId)
          .get();
      final booking = BookingRequestModel.fromMap(
        bookingDoc.data()!,
        bookingDoc.id,
      );

      await _sendNotification(
        toUser: booking.motherUid,
        title: 'Booking Rejected',
        body: '${booking.caretakerName} has rejected your booking request',
        type: 'booking_rejected',
        relatedId: bookingId,
      );
    } catch (e) {
      print('Error rejecting booking: $e');
      rethrow;
    }
  }

  /// Cancel a booking (TRANSACTION-BASED)
  Future<void> cancelBooking(String bookingId, String reason) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final bookingRef = _firestore
            .collection(_bookingsCollection)
            .doc(bookingId);
        final bookingDoc = await transaction.get(bookingRef);

        if (!bookingDoc.exists) {
          throw Exception('Booking not found');
        }

        final booking = BookingRequestModel.fromMap(
          bookingDoc.data()!,
          bookingDoc.id,
        );

        if (!booking.canCancel) {
          throw Exception('Cannot cancel this booking');
        }

        transaction.update(bookingRef, {
          'status': BookingStatus.cancelled.name,
          'cancellationReason': reason,
          'cancelledAt': FieldValue.serverTimestamp(),
        });
      });

      // Send notification to caretaker
      final bookingDoc = await _firestore
          .collection(_bookingsCollection)
          .doc(bookingId)
          .get();
      final booking = BookingRequestModel.fromMap(
        bookingDoc.data()!,
        bookingDoc.id,
      );

      await _sendNotification(
        toUser: booking.caretakerUid,
        title: 'Booking Cancelled',
        body: '${booking.motherName} has cancelled their booking: $reason',
        type: 'booking_cancelled',
        relatedId: bookingId,
      );
    } catch (e) {
      print('Error cancelling booking: $e');
      rethrow;
    }
  }

  // ==================== BOOKING QUERIES ====================

  /// Stream bookings for a mother
  Stream<List<BookingRequestModel>> streamMotherBookings(String motherUid) {
    return _firestore
        .collection(_bookingsCollection)
        .where('motherUid', isEqualTo: motherUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => BookingRequestModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  /// Stream bookings for a caretaker
  Stream<List<BookingRequestModel>> streamCaretakerBookings(
    String caretakerUid,
  ) {
    return _firestore
        .collection(_bookingsCollection)
        .where('caretakerUid', isEqualTo: caretakerUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => BookingRequestModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  /// Get a single booking
  Future<BookingRequestModel?> getBooking(String bookingId) async {
    try {
      final doc = await _firestore
          .collection(_bookingsCollection)
          .doc(bookingId)
          .get();
      if (!doc.exists) return null;
      return BookingRequestModel.fromMap(doc.data()!, doc.id);
    } catch (e) {
      print('Error getting booking: $e');
      return null;
    }
  }

  // ==================== HELPER METHODS ====================

  String _generateChatId(String uid1, String uid2) {
    return uid1.compareTo(uid2) < 0 ? '${uid1}_$uid2' : '${uid2}_$uid1';
  }

  Future<void> _sendNotification({
    required String toUser,
    required String title,
    required String body,
    required String type,
    required String relatedId,
  }) async {
    try {
      await _firestore.collection(_notificationsCollection).add({
        'toUser': toUser,
        'title': title,
        'body': body,
        'type': type,
        'relatedId': relatedId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending notification: $e');
    }
  }
}
