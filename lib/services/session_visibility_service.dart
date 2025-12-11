import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Session status categories
enum SessionStatus {
  upcoming, // Session hasn't started yet (startTime > now)
  active, // Session is currently in progress (now between startTime and endTime)
  completed, // Session has ended (endTime < now)
  unknown, // Cannot determine status
}

/// Service for managing session visibility based on time status
/// Automatically filters and categorizes sessions as upcoming, active, or completed
class SessionVisibilityService {
  /// Determine the status of a session based on its time
  static SessionStatus getSessionStatus({
    required DateTime startTime,
    required DateTime endTime,
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    if (now.isBefore(startTime)) {
      return SessionStatus.upcoming;
    } else if (now.isAfter(endTime)) {
      return SessionStatus.completed;
    } else {
      return SessionStatus.active;
    }
  }

  /// Filter appointments to show only upcoming sessions
  /// Upcoming = sessions that haven't started yet (startTime > now)
  static List<QueryDocumentSnapshot> filterUpcomingSessions(
    List<QueryDocumentSnapshot> docs, {
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      // Get start time from Firestore timestamp
      final startAt = data['startAt'] as Timestamp?;
      if (startAt == null) return false;

      final startTime = startAt.toDate();

      // Only show sessions that haven't started yet
      return startTime.isAfter(now);
    }).toList();
  }

  /// Filter appointments to show only active sessions
  /// Active = sessions currently in progress (now between startTime and endTime)
  static List<QueryDocumentSnapshot> filterActiveSessions(
    List<QueryDocumentSnapshot> docs, {
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      // Get time range from Firestore timestamps
      final startAt = data['startAt'] as Timestamp?;
      final endAt = data['endAt'] as Timestamp?;

      if (startAt == null || endAt == null) return false;

      final startTime = startAt.toDate();
      final endTime = endAt.toDate();

      // Session is active if current time is between start and end
      return now.isAfter(startTime) && now.isBefore(endTime);
    }).toList();
  }

  /// Filter appointments to show only completed sessions
  /// Completed = sessions that have ended (endTime < now)
  static List<QueryDocumentSnapshot> filterCompletedSessions(
    List<QueryDocumentSnapshot> docs, {
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      // Get end time from Firestore timestamp
      final endAt = data['endAt'] as Timestamp?;
      if (endAt == null) return false;

      final endTime = endAt.toDate();

      // Only show sessions that have ended
      return endTime.isBefore(now);
    }).toList();
  }

  /// Auto-update completed sessions in Firestore
  /// This should be called periodically or when displaying sessions
  static Future<void> autoMarkCompletedSessions({
    required String userId,
    bool isDoctor = false,
  }) async {
    final now = DateTime.now();
    final nowTimestamp = Timestamp.fromDate(now);

    final field = isDoctor ? 'doctorId' : 'motherId';

    // Query appointments that might need status update
    final query = await FirebaseFirestore.instance
        .collection('appointments')
        .where(field, isEqualTo: userId)
        .where(
          'status',
          whereIn: ['scheduled', 'paid', 'in_progress', 'rescheduled_pending'],
        )
        .get();

    final batch = FirebaseFirestore.instance.batch();
    int updateCount = 0;

    for (var doc in query.docs) {
      final data = doc.data();
      final endAt = data['endAt'] as Timestamp?;

      if (endAt == null) continue;

      final endTime = endAt.toDate();

      // If session has ended, mark as completed
      if (endTime.isBefore(now)) {
        batch.update(doc.reference, {
          'status': 'completed',
          'completedAt': nowTimestamp,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        updateCount++;
      }
    }

    if (updateCount > 0) {
      await batch.commit();
      if (kDebugMode) {
        print('✅ Auto-marked $updateCount sessions as completed');
      }
    }
  }

  /// Sort sessions by start time (earliest first)
  static List<QueryDocumentSnapshot> sortByStartTime(
    List<QueryDocumentSnapshot> docs, {
    bool ascending = true,
  }) {
    final sorted = List<QueryDocumentSnapshot>.from(docs);

    sorted.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;

      final aStart = (aData['startAt'] as Timestamp?)?.toDate();
      final bStart = (bData['startAt'] as Timestamp?)?.toDate();

      if (aStart == null && bStart == null) return 0;
      if (aStart == null) return ascending ? 1 : -1;
      if (bStart == null) return ascending ? -1 : 1;

      final comparison = aStart.compareTo(bStart);
      return ascending ? comparison : -comparison;
    });

    return sorted;
  }

  /// Get time until session starts (for countdown displays)
  static Duration? getTimeUntilStart(
    DateTime startTime, {
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    if (startTime.isAfter(now)) {
      return startTime.difference(now);
    }
    return null; // Session has already started
  }

  /// Get time remaining in session (for active sessions)
  static Duration? getTimeRemaining(
    DateTime endTime, {
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    if (endTime.isAfter(now)) {
      return endTime.difference(now);
    }
    return null; // Session has already ended
  }

  /// Check if a session can be joined (within join window)
  /// Typically: 10 minutes before start to 2 hours after end
  static bool canJoinSession({
    required DateTime startTime,
    required DateTime endTime,
    Duration earlyJoinWindow = const Duration(minutes: 10),
    Duration lateJoinWindow = const Duration(hours: 2),
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();

    final joinStart = startTime.subtract(earlyJoinWindow);
    final joinEnd = endTime.add(lateJoinWindow);

    return now.isAfter(joinStart) && now.isBefore(joinEnd);
  }

  /// Format time remaining for display
  static String formatTimeRemaining(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours % 24}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  /// Get a user-friendly status label
  static String getStatusLabel(SessionStatus status) {
    return switch (status) {
      SessionStatus.upcoming => 'Upcoming',
      SessionStatus.active => 'Active Now',
      SessionStatus.completed => 'Completed',
      SessionStatus.unknown => 'Unknown',
    };
  }

  /// Get a color for the status (for UI theming)
  static int getStatusColorValue(SessionStatus status) {
    return switch (status) {
      SessionStatus.upcoming => 0xFF5E3A6E, // Purple
      SessionStatus.active => 0xFF4CAF50, // Green
      SessionStatus.completed => 0xFF9E9E9E, // Gray
      SessionStatus.unknown => 0xFF757575, // Dark Gray
    };
  }
}
