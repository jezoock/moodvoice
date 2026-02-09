import 'package:drift/drift.dart';
import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/core/database/tables/check_in_records.dart';

part 'check_in_dao.g.dart';

/// Data Access Object for check-in records (Story 2.2, Task 6)
/// Handles all database operations for the CheckInRecords table
/// Per AC #5: Results stored locally with encryption (via SQLCipher)
@DriftAccessor(tables: [CheckInRecords])
class CheckInDao extends DatabaseAccessor<AppDatabase>
    with _$CheckInDaoMixin {
  CheckInDao(super.db);

  /// Save a check-in result
  /// Returns the inserted row ID
  Future<int> saveCheckIn({
    required int readinessScore,
    required String emotionDetected,
    required String processingType,
    required int durationMs,
    required DateTime timestamp,
    required String coachResponse,
  }) async {
    return into(checkInRecords).insert(
      CheckInRecordsCompanion.insert(
        readinessScore: readinessScore,
        emotionDetected: emotionDetected,
        processingType: processingType,
        durationMs: durationMs,
        timestamp: timestamp,
        coachResponse: coachResponse,
      ),
    );
  }

  /// Get recent check-in records, ordered by timestamp descending
  Future<List<CheckInRecord>> getRecentCheckIns({int limit = 7}) async {
    return (select(checkInRecords)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
          ..limit(limit))
        .get();
  }

  /// Get a single check-in by ID
  Future<CheckInRecord?> getCheckInById(int id) async {
    return (select(checkInRecords)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Get all check-ins (for export or analytics)
  Future<List<CheckInRecord>> getAllCheckIns() async {
    return (select(checkInRecords)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
        .get();
  }

  /// Delete all check-in records (for testing/data reset only)
  Future<void> deleteAll() async {
    await delete(checkInRecords).go();
  }
}
