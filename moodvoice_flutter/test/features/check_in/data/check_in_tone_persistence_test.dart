import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

void main() {
  late AppDatabase database;
  late CheckInRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = CheckInRepository(dao: database.checkInDao);
  });

  tearDown(() async {
    await database.close();
  });

  CheckInResult createTestResult({
    int readinessScore = 7,
    String emotionDetected = 'calm',
  }) {
    return CheckInResult(
      readinessScore: readinessScore,
      emotionDetected: emotionDetected,
      processingType: 'edge',
      durationMs: 5000,
      timestamp: DateTime.utc(2026, 2, 12, 12),
      coachResponse: 'Test response',
    );
  }

  group('Tone level persistence (Story 2.7, Task 5)', () {
    test('tone level is persisted on save', () async {
      final result = createTestResult(readinessScore: 7); // standard
      expect(result.toneLevel, equals('standard'));

      final id = await repository.saveResult(result);
      expect(id, greaterThan(0));

      final results = await repository.getRecentResults();
      expect(results.length, equals(1));
      // toneLevel is computed from score, so it should still be correct
      expect(results.first.toneLevel, equals('standard'));
    });

    test('neutral tone level persisted correctly', () async {
      final result = createTestResult(
        readinessScore: 4,
        emotionDetected: 'tired',
      );
      expect(result.toneLevel, equals('neutral'));

      await repository.saveResult(result);
      final results = await repository.getRecentResults();
      expect(results.first.toneLevel, equals('neutral'));
    });

    test('clinical tone level persisted correctly', () async {
      final result = createTestResult(
        readinessScore: 1,
        emotionDetected: 'overwhelmed',
      );
      expect(result.toneLevel, equals('clinical'));

      await repository.saveResult(result);
      final results = await repository.getRecentResults();
      expect(results.first.toneLevel, equals('clinical'));
    });

    test('tone distribution counts correctly', () async {
      // Save 3 standard, 2 neutral, 1 clinical
      for (var i = 0; i < 3; i++) {
        await repository.saveResult(createTestResult(readinessScore: 7));
      }
      for (var i = 0; i < 2; i++) {
        await repository.saveResult(createTestResult(
          readinessScore: 4,
          emotionDetected: 'tired',
        ));
      }
      await repository.saveResult(createTestResult(
        readinessScore: 1,
        emotionDetected: 'overwhelmed',
      ));

      final distribution = await repository.getToneLevelDistribution();
      expect(distribution['standard'], equals(3));
      expect(distribution['neutral'], equals(2));
      expect(distribution['clinical'], equals(1));
    });

    test('empty DB returns empty distribution', () async {
      final distribution = await repository.getToneLevelDistribution();
      expect(distribution, isEmpty);
    });

    test('all 3 tones tracked separately', () async {
      await repository.saveResult(createTestResult(readinessScore: 8));
      await repository.saveResult(createTestResult(
        readinessScore: 5,
        emotionDetected: 'mixed',
      ));
      await repository.saveResult(createTestResult(
        readinessScore: 2,
        emotionDetected: 'sad',
      ));

      final distribution = await repository.getToneLevelDistribution();
      expect(distribution.keys, containsAll(['standard', 'neutral', 'clinical']));
      expect(distribution.length, equals(3));
    });
  });
}
