import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/providers/confirmation_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

class _MockCheckInRepository implements CheckInRepository {
  final List<CheckInResult> _results;
  _MockCheckInRepository(this._results);

  @override
  Future<int> saveResult(CheckInResult result) async => 1;

  @override
  Future<bool> confirmResult(
    int checkInId, {
    required String confirmedEmotion,
    String? notes,
  }) async =>
      true;

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async =>
      _results;

  @override
  Future<List<CheckInResult>> getAllResults() async => _results;

  @override
  Future<void> deleteAll() async {}

  @override
  Future<double?> getAverageScore({int limit = 7}) async => null;

  @override
  Future<Map<String, int>> getToneLevelDistribution() async => {};
}

CheckInResult _makeResult({
  bool isConfirmed = false,
  bool wasCorrected = false,
}) {
  return CheckInResult(
    readinessScore: 7,
    emotionDetected: 'calm',
    processingType: 'edge',
    durationMs: 5000,
    timestamp: DateTime.utc(2026, 2, 10),
    coachResponse: 'Test',
    isConfirmed: isConfirmed,
    wasCorrected: wasCorrected,
  );
}

void main() {
  group('ConfirmationStats', () {
    test('correctionRate is 0 when no interactions', () {
      const stats = ConfirmationStats(
        totalCheckIns: 5,
        confirmed: 0,
        corrected: 0,
        skipped: 5,
      );
      expect(stats.correctionRate, equals(0));
    });

    test('correctionRate calculates correctly', () {
      const stats = ConfirmationStats(
        totalCheckIns: 10,
        confirmed: 6,
        corrected: 4,
        skipped: 0,
      );
      expect(stats.correctionRate, equals(0.4));
    });

    test('confirmationRate calculates correctly', () {
      const stats = ConfirmationStats(
        totalCheckIns: 10,
        confirmed: 8,
        corrected: 2,
        skipped: 0,
      );
      expect(stats.confirmationRate, equals(0.8));
    });

    test('equality works', () {
      const a = ConfirmationStats(
        totalCheckIns: 5,
        confirmed: 3,
        corrected: 1,
        skipped: 1,
      );
      const b = ConfirmationStats(
        totalCheckIns: 5,
        confirmed: 3,
        corrected: 1,
        skipped: 1,
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });

  group('confirmationStatsProvider', () {
    test('returns correct stats from repository', () async {
      final results = [
        _makeResult(isConfirmed: true, wasCorrected: false),
        _makeResult(isConfirmed: true, wasCorrected: true),
        _makeResult(isConfirmed: true, wasCorrected: false),
        _makeResult(), // skipped
      ];

      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider
              .overrideWithValue(_MockCheckInRepository(results)),
        ],
      );
      addTearDown(container.dispose);

      final stats = await container.read(confirmationStatsProvider.future);
      expect(stats.totalCheckIns, equals(4));
      expect(stats.confirmed, equals(2));
      expect(stats.corrected, equals(1));
      expect(stats.skipped, equals(1));
    });

    test('returns zero stats for empty repository', () async {
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider
              .overrideWithValue(_MockCheckInRepository([])),
        ],
      );
      addTearDown(container.dispose);

      final stats = await container.read(confirmationStatsProvider.future);
      expect(stats.totalCheckIns, equals(0));
      expect(stats.confirmed, equals(0));
      expect(stats.corrected, equals(0));
      expect(stats.skipped, equals(0));
      expect(stats.correctionRate, equals(0));
    });
  });
}
