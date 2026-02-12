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
    String processingType = 'edge',
    int durationMs = 5000,
    DateTime? timestamp,
    String coachResponse = 'Test response',
    String? confirmedEmotion,
    bool isConfirmed = false,
    bool wasCorrected = false,
    String? userNotes,
  }) {
    return CheckInResult(
      readinessScore: readinessScore,
      emotionDetected: emotionDetected,
      processingType: processingType,
      durationMs: durationMs,
      timestamp: timestamp ?? DateTime.utc(2026, 2, 9, 12),
      coachResponse: coachResponse,
      confirmedEmotion: confirmedEmotion,
      isConfirmed: isConfirmed,
      wasCorrected: wasCorrected,
      userNotes: userNotes,
    );
  }

  group('CheckInRepository', () {
    test('saveResult stores a check-in result and returns ID', () async {
      final result = createTestResult();
      final id = await repository.saveResult(result);
      expect(id, greaterThan(0));
    });

    test('getRecentResults returns saved results', () async {
      final result = createTestResult();
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      expect(results, hasLength(1));
      expect(results.first.readinessScore, equals(7));
      expect(results.first.emotionDetected, equals('calm'));
      expect(results.first.processingType, equals('edge'));
      expect(results.first.durationMs, equals(5000));
      expect(results.first.coachResponse, equals('Test response'));
    });

    test('getRecentResults returns results ordered by timestamp desc',
        () async {
      await repository.saveResult(
        createTestResult(
          readinessScore: 5,
          timestamp: DateTime.utc(2026, 2, 9, 10),
        ),
      );
      await repository.saveResult(
        createTestResult(
          readinessScore: 8,
          timestamp: DateTime.utc(2026, 2, 9, 14),
        ),
      );
      await repository.saveResult(
        createTestResult(
          readinessScore: 6,
          timestamp: DateTime.utc(2026, 2, 9, 12),
        ),
      );

      final results = await repository.getRecentResults();
      expect(results, hasLength(3));
      expect(results[0].readinessScore, equals(8)); // newest first
      expect(results[1].readinessScore, equals(6));
      expect(results[2].readinessScore, equals(5)); // oldest last
    });

    test('getRecentResults respects limit parameter', () async {
      for (var i = 1; i <= 10; i++) {
        await repository.saveResult(
          createTestResult(
            readinessScore: i,
            timestamp: DateTime.utc(2026, 2, i),
          ),
        );
      }

      final results = await repository.getRecentResults(limit: 3);
      expect(results, hasLength(3));
    });

    test('getRecentResults default limit is 7', () async {
      for (var i = 1; i <= 10; i++) {
        await repository.saveResult(
          createTestResult(
            readinessScore: i,
            timestamp: DateTime.utc(2026, 2, i),
          ),
        );
      }

      final results = await repository.getRecentResults();
      expect(results, hasLength(7));
    });

    test('getAllResults returns all saved results', () async {
      for (var i = 1; i <= 10; i++) {
        await repository.saveResult(
          createTestResult(
            readinessScore: i,
            timestamp: DateTime.utc(2026, 2, i),
          ),
        );
      }

      final results = await repository.getAllResults();
      expect(results, hasLength(10));
    });

    test('saveResult preserves all fields accurately', () async {
      final timestamp = DateTime.utc(2026, 1, 15, 8, 30);
      final result = createTestResult(
        readinessScore: 3,
        emotionDetected: 'sad',
        processingType: 'cloud',
        durationMs: 12000,
        timestamp: timestamp,
        coachResponse: 'Take it easy today',
      );
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.readinessScore, equals(3));
      expect(saved.emotionDetected, equals('sad'));
      expect(saved.processingType, equals('cloud'));
      expect(saved.durationMs, equals(12000));
      expect(saved.timestamp.toUtc(), equals(timestamp));
      expect(saved.coachResponse, equals('Take it easy today'));
    });

    test('deleteAll removes all records', () async {
      await repository.saveResult(createTestResult());
      await repository.saveResult(createTestResult());

      await repository.deleteAll();

      final results = await repository.getAllResults();
      expect(results, isEmpty);
    });

    test('empty database returns empty list', () async {
      final results = await repository.getRecentResults();
      expect(results, isEmpty);
    });

    // Story 2.4 — Nuance fields persistence
    test('saveResult persists nuance fields', () async {
      final result = CheckInResult(
        readinessScore: 4,
        emotionDetected: 'anxious',
        processingType: 'edge',
        durationMs: 8000,
        timestamp: DateTime.utc(2026, 2, 10, 12),
        coachResponse: 'Test response',
        secondaryEmotions: ['stressed', 'tired'],
        intensity: 'strong',
        confidence: 0.82,
      );
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.secondaryEmotions, equals(['stressed', 'tired']));
      expect(saved.intensity, equals('strong'));
      expect(saved.confidence, equals(0.82));
    });

    test('saveResult with empty secondary emotions saves null', () async {
      final result = createTestResult();
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.secondaryEmotions, isEmpty);
      expect(saved.intensity, equals('moderate'));
      expect(saved.confidence, equals(0.7));
    });

    test('nuance fields roundtrip preserves data', () async {
      final original = CheckInResult(
        readinessScore: 3,
        emotionDetected: 'stressed',
        processingType: 'cloud',
        durationMs: 10000,
        timestamp: DateTime.utc(2026, 2, 10, 8),
        coachResponse: 'Tough moment',
        secondaryEmotions: ['anxious'],
        intensity: 'moderate',
        confidence: 0.65,
      );
      await repository.saveResult(original);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.emotionDetected, equals(original.emotionDetected));
      expect(saved.secondaryEmotions, equals(original.secondaryEmotions));
      expect(saved.intensity, equals(original.intensity));
      expect(saved.confidence, equals(original.confidence));
    });

    // Story 2.5 — Confirmation fields persistence
    test('saveResult persists confirmation fields', () async {
      final result = createTestResult(
        emotionDetected: 'anxious',
        confirmedEmotion: 'stressed',
        isConfirmed: true,
        wasCorrected: true,
        userNotes: 'Work deadline',
      );
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.confirmedEmotion, equals('stressed'));
      expect(saved.isConfirmed, isTrue);
      expect(saved.wasCorrected, isTrue);
      expect(saved.userNotes, equals('Work deadline'));
    });

    test('saveResult without confirmation uses defaults', () async {
      final result = createTestResult();
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.confirmedEmotion, isNull);
      expect(saved.isConfirmed, isFalse);
      expect(saved.wasCorrected, isFalse);
      expect(saved.userNotes, isNull);
    });

    test('saveResult with confirmed same emotion', () async {
      final result = createTestResult(
        emotionDetected: 'calm',
        confirmedEmotion: 'calm',
        isConfirmed: true,
        wasCorrected: false,
      );
      await repository.saveResult(result);

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.confirmedEmotion, equals('calm'));
      expect(saved.isConfirmed, isTrue);
      expect(saved.wasCorrected, isFalse);
    });

    test('confirmResult updates existing record', () async {
      final result = createTestResult(emotionDetected: 'calm');
      final id = await repository.saveResult(result);

      await repository.confirmResult(
        id,
        confirmedEmotion: 'calm',
      );

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.confirmedEmotion, equals('calm'));
      expect(saved.isConfirmed, isTrue);
      expect(saved.wasCorrected, isFalse);
    });

    test('confirmResult with correction marks wasCorrected', () async {
      final result = createTestResult(emotionDetected: 'calm');
      final id = await repository.saveResult(result);

      await repository.confirmResult(
        id,
        confirmedEmotion: 'anxious',
        notes: 'Feeling on edge today',
      );

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.confirmedEmotion, equals('anxious'));
      expect(saved.isConfirmed, isTrue);
      expect(saved.wasCorrected, isTrue);
      expect(saved.userNotes, equals('Feeling on edge today'));
    });

    test('confirmResult with notes', () async {
      final result = createTestResult(emotionDetected: 'tired');
      final id = await repository.saveResult(result);

      await repository.confirmResult(
        id,
        confirmedEmotion: 'tired',
        notes: 'Long day at work',
      );

      final results = await repository.getRecentResults();
      final saved = results.first;
      expect(saved.confirmedEmotion, equals('tired'));
      expect(saved.userNotes, equals('Long day at work'));
    });

    // Story 2.6 — Baseline aggregate query
    group('getAverageScore (Story 2.6)', () {
      test('returns null with 0 records', () async {
        final avg = await repository.getAverageScore();
        expect(avg, isNull);
      });

      test('returns score with 1 record', () async {
        await repository.saveResult(createTestResult(readinessScore: 7));
        final avg = await repository.getAverageScore();
        expect(avg, 7.0);
      });

      test('returns average with 3 records', () async {
        await repository.saveResult(createTestResult(
          readinessScore: 5,
          timestamp: DateTime.utc(2026, 2, 1),
        ));
        await repository.saveResult(createTestResult(
          readinessScore: 7,
          timestamp: DateTime.utc(2026, 2, 2),
        ));
        await repository.saveResult(createTestResult(
          readinessScore: 9,
          timestamp: DateTime.utc(2026, 2, 3),
        ));
        final avg = await repository.getAverageScore();
        expect(avg, 7.0);
      });

      test('returns average of last 7 with 10 records', () async {
        for (var i = 1; i <= 10; i++) {
          await repository.saveResult(createTestResult(
            readinessScore: i,
            timestamp: DateTime.utc(2026, 2, i),
          ));
        }
        // Last 7 (by timestamp desc): 10, 9, 8, 7, 6, 5, 4 → avg = 7.0
        final avg = await repository.getAverageScore();
        expect(avg, 7.0);
      });

      test('respects custom limit', () async {
        for (var i = 1; i <= 10; i++) {
          await repository.saveResult(createTestResult(
            readinessScore: i,
            timestamp: DateTime.utc(2026, 2, i),
          ));
        }
        // Last 3 (by timestamp desc): 10, 9, 8 → avg ≈ 9.0
        final avg = await repository.getAverageScore(limit: 3);
        expect(avg, 9.0);
      });

      test('handles fractional averages', () async {
        await repository.saveResult(createTestResult(
          readinessScore: 3,
          timestamp: DateTime.utc(2026, 2, 1),
        ));
        await repository.saveResult(createTestResult(
          readinessScore: 4,
          timestamp: DateTime.utc(2026, 2, 2),
        ));
        final avg = await repository.getAverageScore();
        expect(avg, 3.5);
      });

      test('uses most recent records by timestamp', () async {
        // Older records: low scores
        await repository.saveResult(createTestResult(
          readinessScore: 1,
          timestamp: DateTime.utc(2026, 1, 1),
        ));
        await repository.saveResult(createTestResult(
          readinessScore: 2,
          timestamp: DateTime.utc(2026, 1, 2),
        ));
        // Recent records: high scores
        await repository.saveResult(createTestResult(
          readinessScore: 9,
          timestamp: DateTime.utc(2026, 2, 1),
        ));
        await repository.saveResult(createTestResult(
          readinessScore: 10,
          timestamp: DateTime.utc(2026, 2, 2),
        ));
        // With limit 2, should use the most recent: 10, 9 → avg = 9.5
        final avg = await repository.getAverageScore(limit: 2);
        expect(avg, 9.5);
      });

      test('returns null after deleteAll', () async {
        await repository.saveResult(createTestResult(readinessScore: 7));
        await repository.deleteAll();
        final avg = await repository.getAverageScore();
        expect(avg, isNull);
      });

      test('returns exact value with all same scores', () async {
        for (var i = 0; i < 5; i++) {
          await repository.saveResult(createTestResult(
            readinessScore: 6,
            timestamp: DateTime.utc(2026, 2, i + 1),
          ));
        }
        final avg = await repository.getAverageScore();
        expect(avg, 6.0);
      });

      test('works with limit 1', () async {
        await repository.saveResult(createTestResult(
          readinessScore: 3,
          timestamp: DateTime.utc(2026, 2, 1),
        ));
        await repository.saveResult(createTestResult(
          readinessScore: 8,
          timestamp: DateTime.utc(2026, 2, 2),
        ));
        // limit 1 → just the most recent (8)
        final avg = await repository.getAverageScore(limit: 1);
        expect(avg, 8.0);
      });
    });
  });
}
