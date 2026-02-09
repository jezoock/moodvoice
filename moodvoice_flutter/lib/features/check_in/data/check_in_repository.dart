import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/core/database/daos/check_in_dao.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Repository for persisting check-in results (Story 2.2, Task 6)
/// Per AC #5: Results stored locally with encryption (via SQLCipher/Drift)
class CheckInRepository {
  CheckInRepository({required CheckInDao dao}) : _dao = dao;

  final CheckInDao _dao;

  /// Save a check-in result to encrypted local storage
  Future<int> saveResult(CheckInResult result) {
    return _dao.saveCheckIn(
      readinessScore: result.readinessScore,
      emotionDetected: result.emotionDetected,
      processingType: result.processingType,
      durationMs: result.durationMs,
      timestamp: result.timestamp,
      coachResponse: result.coachResponse,
    );
  }

  /// Get recent check-in results
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async {
    final records = await _dao.getRecentCheckIns(limit: limit);
    return records.map(_toResult).toList();
  }

  /// Get all check-in results
  Future<List<CheckInResult>> getAllResults() async {
    final records = await _dao.getAllCheckIns();
    return records.map(_toResult).toList();
  }

  /// Delete all records (for testing/data reset)
  Future<void> deleteAll() => _dao.deleteAll();

  CheckInResult _toResult(CheckInRecord record) {
    return CheckInResult(
      readinessScore: record.readinessScore,
      emotionDetected: record.emotionDetected,
      processingType: record.processingType,
      durationMs: record.durationMs,
      timestamp: record.timestamp,
      coachResponse: record.coachResponse,
    );
  }
}
