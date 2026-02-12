import 'dart:convert';

import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/core/database/daos/check_in_dao.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Repository for persisting check-in results (Story 2.2, Task 6; extended Story 2.4)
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
      secondaryEmotions: result.secondaryEmotions.isNotEmpty
          ? jsonEncode(result.secondaryEmotions)
          : null,
      intensity: result.intensity,
      confidence: result.confidence,
      confirmedEmotion: result.confirmedEmotion,
      isConfirmed: result.isConfirmed ? true : null,
      wasCorrected: result.wasCorrected ? true : null,
      userNotes: result.userNotes,
      toneLevel: result.toneLevel,
    );
  }

  /// Confirm or correct an existing check-in result (Story 2.5)
  Future<bool> confirmResult(
    int checkInId, {
    required String confirmedEmotion,
    String? notes,
  }) async {
    // Look up the original to determine if this is a correction
    final record = await _dao.getCheckInById(checkInId);
    if (record == null) return false;

    final wasCorrected = confirmedEmotion != record.emotionDetected;
    return _dao.updateConfirmation(
      checkInId,
      confirmedEmotion: confirmedEmotion,
      wasCorrected: wasCorrected,
      userNotes: notes,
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

  /// Get average readiness score from last N check-ins (Story 2.6)
  /// Returns null if no records exist.
  Future<double?> getAverageScore({int limit = 7}) {
    return _dao.getAverageReadinessScore(limit: limit);
  }

  /// Get tone level distribution for pattern analysis (Story 2.7)
  /// Returns Map<String, int> counting check-ins per tone level.
  Future<Map<String, int>> getToneLevelDistribution() {
    return _dao.getToneLevelDistribution();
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
      secondaryEmotions: record.secondaryEmotions != null
          ? (jsonDecode(record.secondaryEmotions!) as List<dynamic>)
              .cast<String>()
          : const [],
      intensity: record.intensity ?? 'moderate',
      confidence: record.confidence ?? 0.7,
      confirmedEmotion: record.confirmedEmotion,
      isConfirmed: record.isConfirmed ?? false,
      wasCorrected: record.wasCorrected ?? false,
      userNotes: record.userNotes,
    );
  }
}
