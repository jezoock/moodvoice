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
    String? secondaryEmotions,
    String? intensity,
    double? confidence,
    String? confirmedEmotion,
    bool? isConfirmed,
    bool? wasCorrected,
    String? userNotes,
    String? toneLevel,
  }) async {
    return into(checkInRecords).insert(
      CheckInRecordsCompanion.insert(
        readinessScore: readinessScore,
        emotionDetected: emotionDetected,
        processingType: processingType,
        durationMs: durationMs,
        timestamp: timestamp,
        coachResponse: coachResponse,
        secondaryEmotions: secondaryEmotions != null
            ? Value(secondaryEmotions)
            : const Value.absent(),
        intensity: intensity != null
            ? Value(intensity)
            : const Value.absent(),
        confidence: confidence != null
            ? Value(confidence)
            : const Value.absent(),
        confirmedEmotion: confirmedEmotion != null
            ? Value(confirmedEmotion)
            : const Value.absent(),
        isConfirmed: isConfirmed != null
            ? Value(isConfirmed)
            : const Value.absent(),
        wasCorrected: wasCorrected != null
            ? Value(wasCorrected)
            : const Value.absent(),
        userNotes: userNotes != null
            ? Value(userNotes)
            : const Value.absent(),
        toneLevel: toneLevel != null
            ? Value(toneLevel)
            : const Value.absent(),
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

  /// Update confirmation fields on an existing check-in record (Story 2.5)
  Future<bool> updateConfirmation(
    int id, {
    required String confirmedEmotion,
    required bool wasCorrected,
    String? userNotes,
  }) async {
    final rows = await (update(checkInRecords)
          ..where((t) => t.id.equals(id)))
        .write(
      CheckInRecordsCompanion(
        confirmedEmotion: Value(confirmedEmotion),
        isConfirmed: const Value(true),
        wasCorrected: Value(wasCorrected),
        userNotes: userNotes != null
            ? Value(userNotes)
            : const Value.absent(),
      ),
    );
    return rows > 0;
  }

  /// Get average readiness score from the last N check-ins (Story 2.6)
  /// Returns null if no records exist. Fetches rows and computes in Dart.
  Future<double?> getAverageReadinessScore({int limit = 7}) async {
    final rows = await (select(checkInRecords)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
          ..limit(limit))
        .get();
    if (rows.isEmpty) return null;

    final sum = rows.fold<int>(0, (s, r) => s + r.readinessScore);
    return sum / rows.length;
  }

  /// Get tone level distribution (Story 2.7)
  /// Returns Map<String, int> counting check-ins per tone level.
  Future<Map<String, int>> getToneLevelDistribution() async {
    final rows = await select(checkInRecords).get();
    final distribution = <String, int>{};
    for (final row in rows) {
      final tone = row.toneLevel;
      if (tone != null) {
        distribution[tone] = (distribution[tone] ?? 0) + 1;
      }
    }
    return distribution;
  }

  /// Delete all check-in records (for testing/data reset only)
  Future<void> deleteAll() async {
    await delete(checkInRecords).go();
  }
}
