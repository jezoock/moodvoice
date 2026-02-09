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
  }) {
    return CheckInResult(
      readinessScore: readinessScore,
      emotionDetected: emotionDetected,
      processingType: processingType,
      durationMs: durationMs,
      timestamp: timestamp ?? DateTime.utc(2026, 2, 9, 12, 0),
      coachResponse: coachResponse,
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
      await repository.saveResult(createTestResult(
        readinessScore: 5,
        timestamp: DateTime.utc(2026, 2, 9, 10, 0),
      ));
      await repository.saveResult(createTestResult(
        readinessScore: 8,
        timestamp: DateTime.utc(2026, 2, 9, 14, 0),
      ));
      await repository.saveResult(createTestResult(
        readinessScore: 6,
        timestamp: DateTime.utc(2026, 2, 9, 12, 0),
      ));

      final results = await repository.getRecentResults();
      expect(results, hasLength(3));
      expect(results[0].readinessScore, equals(8)); // newest first
      expect(results[1].readinessScore, equals(6));
      expect(results[2].readinessScore, equals(5)); // oldest last
    });

    test('getRecentResults respects limit parameter', () async {
      for (var i = 1; i <= 10; i++) {
        await repository.saveResult(createTestResult(
          readinessScore: i,
          timestamp: DateTime.utc(2026, 2, i),
        ));
      }

      final results = await repository.getRecentResults(limit: 3);
      expect(results, hasLength(3));
    });

    test('getRecentResults default limit is 7', () async {
      for (var i = 1; i <= 10; i++) {
        await repository.saveResult(createTestResult(
          readinessScore: i,
          timestamp: DateTime.utc(2026, 2, i),
        ));
      }

      final results = await repository.getRecentResults();
      expect(results, hasLength(7));
    });

    test('getAllResults returns all saved results', () async {
      for (var i = 1; i <= 10; i++) {
        await repository.saveResult(createTestResult(
          readinessScore: i,
          timestamp: DateTime.utc(2026, 2, i),
        ));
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
  });
}
