import 'package:cloud_firestore/cloud_firestore.dart';

/// ONE-TIME DATA MIGRATION SCRIPT
///
/// Purpose: Migrate from dual collection pattern to single collection
/// - Consolidates data from `job_requests` into `caretaker_bookings`
/// - Ensures data consistency
/// - Cleans up duplicate entries
///
/// HOW TO RUN:
/// 1. Create a temporary admin screen or button in your app
/// 2. Call `BookingDataMigration.runFullMigration()`
/// 3. Monitor console for progress
/// 4. Verify data integrity after migration
/// 5. Once verified, call `BookingDataMigration.deleteJobRequestsCollection()`
class BookingDataMigration {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Run the complete migration process
  static Future<void> runFullMigration() async {
    print('═══════════════════════════════════════════════════════');
    print('   STARTING BOOKING DATA MIGRATION');
    print('═══════════════════════════════════════════════════════');

    await migrateJobRequestsToBookings();

    print('═══════════════════════════════════════════════════════');
    print('   MIGRATION COMPLETE');
    print('   Next step: Verify data then delete job_requests');
    print('═══════════════════════════════════════════════════════');
  }

  /// Migrate all job_requests to caretaker_bookings
  static Future<void> migrateJobRequestsToBookings() async {
    print('\n🚀 Starting migration from job_requests to caretaker_bookings...\n');

    try {
      // Get all job_requests
      final jobRequestsSnapshot = await _firestore
          .collection('job_requests')
          .orderBy('createdAt', descending: true)
          .get();

      print('📊 Found ${jobRequestsSnapshot.docs.length} job requests to process\n');

      int migrated = 0;
      int skipped = 0;
      int failed = 0;

      for (final jobDoc in jobRequestsSnapshot.docs) {
        try {
          final jobData = jobDoc.data();
          final motherUid = jobData['motherUid'] ?? '';
          final caretakerUid = jobData['caretakerUid'] ?? '';
          final createdAt = jobData['createdAt'] as Timestamp?;

          // Validate required fields
          if (motherUid.isEmpty || caretakerUid.isEmpty) {
            print('⚠️  Skipping ${jobDoc.id}: Missing UIDs');
            skipped++;
            continue;
          }

          // Check if booking already exists in caretaker_bookings
          final existingQuery = await _firestore
              .collection('caretaker_bookings')
              .where('motherUid', isEqualTo: motherUid)
              .where('caretakerUid', isEqualTo: caretakerUid)
              .where('createdAt', isEqualTo: createdAt)
              .get();

          if (existingQuery.docs.isNotEmpty) {
            print('⏭️  Skipping ${jobDoc.id}: Already exists in caretaker_bookings');
            skipped++;
            continue;
          }

          // Transform services from job_requests format to caretaker_bookings format
          final services = _transformServices(jobData['services']);

          // Create booking in caretaker_bookings
          await _firestore.collection('caretaker_bookings').add({
            'motherUid': motherUid,
            'motherName': jobData['motherName'] ?? '',
            'caretakerUid': caretakerUid,
            'caretakerName': jobData['caretakerName'] ?? '',
            'caretakerEmail': jobData['caretakerEmail'] ?? '',
            'caretakerPhone': jobData['caretakerPhone'] ?? '',
            'services': services,
            'totalAmount': (jobData['totalAmount'] ?? 0).toDouble(),
            'status': jobData['status'] ?? 'pending',
            'cancellationReason': jobData['cancellationReason'] ?? '',
            'createdAt': createdAt ?? FieldValue.serverTimestamp(),
            'acceptedAt': jobData['acceptedAt'],
            'rejectedAt': jobData['rejectedAt'],
            'cancelledAt': jobData['cancelledAt'],
            'completedAt': null,
          });

          migrated++;
          print('✅ Migrated ${jobDoc.id} (${migrated}/${jobRequestsSnapshot.docs.length})');
        } catch (e) {
          failed++;
          print('❌ Failed to migrate ${jobDoc.id}: $e');
        }
      }

      print('\n═══════════════════════════════════════════════════════');
      print('   MIGRATION SUMMARY');
      print('═══════════════════════════════════════════════════════');
      print('✅ Migrated:  $migrated');
      print('⏭️  Skipped:   $skipped');
      print('❌ Failed:    $failed');
      print('📊 Total:     ${jobRequestsSnapshot.docs.length}');
      print('═══════════════════════════════════════════════════════\n');
    } catch (e) {
      print('❌ Migration error: $e');
      rethrow;
    }
  }

  /// Transform services from various formats to standardized format
  static List<Map<String, dynamic>> _transformServices(dynamic servicesData) {
    if (servicesData == null) return [];

    if (servicesData is List) {
      return servicesData.map((service) {
        if (service is String) {
          // Legacy format: just service name
          return {
            'serviceName': service,
            'price': 0.0,
          };
        } else if (service is Map) {
          // Modern format with name and price
          return {
            'serviceName': service['serviceName'] ?? '',
            'price': (service['price'] ?? 0).toDouble(),
          };
        }
        return {
          'serviceName': '',
          'price': 0.0,
        };
      }).toList();
    }

    return [];
  }

  /// Delete the job_requests collection (ONLY after verifying migration)
  static Future<void> deleteJobRequestsCollection() async {
    print('\n🗑️  DELETING job_requests collection...\n');

    try {
      // Get all documents in batches (Firestore limit is 500 per batch)
      final snapshot = await _firestore
          .collection('job_requests')
          .orderBy(FieldPath.documentId)
          .get();

      if (snapshot.docs.isEmpty) {
        print('ℹ️  No documents to delete in job_requests collection');
        return;
      }

      print('📊 Found ${snapshot.docs.length} documents to delete');

      // Delete in batches of 500
      final batchSize = 500;
      var deletedCount = 0;

      for (var i = 0; i < snapshot.docs.length; i += batchSize) {
        final batch = _firestore.batch();
        final end = (i + batchSize < snapshot.docs.length)
            ? i + batchSize
            : snapshot.docs.length;

        for (var j = i; j < end; j++) {
          batch.delete(snapshot.docs[j].reference);
        }

        await batch.commit();
        deletedCount += (end - i);
        print('🗑️  Deleted $deletedCount/${snapshot.docs.length} documents');
      }

      print('\n✅ Successfully deleted ${snapshot.docs.length} documents from job_requests');
      print('ℹ️  Note: The collection name will still exist in Firestore until all indexes are cleared');
    } catch (e) {
      print('❌ Deletion error: $e');
      rethrow;
    }
  }

  /// Verify data integrity after migration
  static Future<void> verifyMigration() async {
    print('\n🔍 VERIFYING MIGRATION...\n');

    try {
      final jobRequestsCount = (await _firestore.collection('job_requests').get()).docs.length;
      final caretakerBookingsCount = (await _firestore.collection('caretaker_bookings').get()).docs.length;

      print('📊 Job Requests:       $jobRequestsCount');
      print('📊 Caretaker Bookings: $caretakerBookingsCount');

      if (jobRequestsCount == 0) {
        print('\n⚠️  WARNING: No job_requests found. Migration may have already been run.');
      } else if (caretakerBookingsCount < jobRequestsCount) {
        print('\n⚠️  WARNING: Fewer caretaker_bookings than job_requests.');
        print('   This may indicate some records failed to migrate.');
      } else {
        print('\n✅ Counts look reasonable. Manually verify a few records before deleting job_requests.');
      }

      // Sample a few records
      print('\n📋 Sample records to verify manually:\n');
      final sample = await _firestore
          .collection('caretaker_bookings')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      for (final doc in sample.docs) {
        final data = doc.data();
        print('   ID: ${doc.id}');
        print('   Mother: ${data['motherName']}');
        print('   Caretaker: ${data['caretakerName']}');
        print('   Status: ${data['status']}');
        print('   Services: ${(data['services'] as List?)?.length ?? 0}');
        print('   ---');
      }
    } catch (e) {
      print('❌ Verification error: $e');
    }
  }

  /// Export data to JSON for backup (console output)
  static Future<void> exportBackup() async {
    print('\n💾 EXPORTING BACKUP DATA...\n');

    try {
      final jobRequests = await _firestore.collection('job_requests').get();
      final caretakerBookings = await _firestore.collection('caretaker_bookings').get();

      print('═══════════════════════════════════════════════════════');
      print('JOB REQUESTS BACKUP (${jobRequests.docs.length} records)');
      print('═══════════════════════════════════════════════════════');
      for (final doc in jobRequests.docs) {
        print('${doc.id}: ${doc.data()}');
      }

      print('\n═══════════════════════════════════════════════════════');
      print('CARETAKER BOOKINGS BACKUP (${caretakerBookings.docs.length} records)');
      print('═══════════════════════════════════════════════════════');
      for (final doc in caretakerBookings.docs) {
        print('${doc.id}: ${doc.data()}');
      }

      print('\n✅ Backup exported to console. Copy and save this output.');
    } catch (e) {
      print('❌ Export error: $e');
    }
  }
}

/// Example usage in a Flutter admin screen:
///
/// ```dart
/// ElevatedButton(
///   onPressed: () async {
///     await BookingDataMigration.runFullMigration();
///   },
///   child: Text('Run Migration'),
/// ),
///
/// ElevatedButton(
///   onPressed: () async {
///     await BookingDataMigration.verifyMigration();
///   },
///   child: Text('Verify Migration'),
/// ),
///
/// ElevatedButton(
///   onPressed: () async {
///     await BookingDataMigration.deleteJobRequestsCollection();
///   },
///   child: Text('Delete Old Collection'),
/// ),
/// ```
