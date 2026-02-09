import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/guided_check_in_repository.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GuidedCheckInRepository', () {
    late SharedPreferences prefs;
    late GuidedCheckInRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repository = GuidedCheckInRepository(prefs);
    });

    group('hasCompletedFirstCheckIn', () {
      test('returns false initially', () {
        expect(repository.hasCompletedFirstCheckIn(), isFalse);
      });

      test('returns true after saving a result', () async {
        final result = CheckInResult.now(
          readinessScore: 7,
          emotionDetected: 'calm',
          processingType: 'edge',
          durationMs: 15000,
          coachResponse: 'Test response',
        );
        await repository.saveFirstCheckInResult(result);
        expect(repository.hasCompletedFirstCheckIn(), isTrue);
      });
    });

    group('isOnboardingComplete', () {
      test('returns false initially', () {
        expect(repository.isOnboardingComplete(), isFalse);
      });

      test('returns true after marking complete', () async {
        await repository.markOnboardingComplete();
        expect(repository.isOnboardingComplete(), isTrue);
      });
    });

    group('saveFirstCheckInResult', () {
      test('saves result and marks first check-in complete', () async {
        final result = CheckInResult.now(
          readinessScore: 5,
          emotionDetected: 'mixed',
          processingType: 'cloud',
          durationMs: 20000,
          coachResponse: 'Some mixed signals.',
        );

        await repository.saveFirstCheckInResult(result);

        expect(repository.hasCompletedFirstCheckIn(), isTrue);
      });

      test('saved result can be retrieved', () async {
        final result = CheckInResult(
          readinessScore: 8,
          emotionDetected: 'happy',
          processingType: 'edge',
          durationMs: 12000,
          timestamp: DateTime.utc(2026, 2, 8, 14, 30),
          coachResponse: 'Feeling good today.',
        );

        await repository.saveFirstCheckInResult(result);
        final retrieved = repository.getFirstCheckInResult();

        expect(retrieved, isNotNull);
        expect(retrieved!.readinessScore, equals(8));
        expect(retrieved.emotionDetected, equals('happy'));
        expect(retrieved.processingType, equals('edge'));
        expect(retrieved.durationMs, equals(12000));
        expect(retrieved.coachResponse, equals('Feeling good today.'));
      });
    });

    group('getFirstCheckInResult', () {
      test('returns null when no result saved', () {
        expect(repository.getFirstCheckInResult(), isNull);
      });

      test('returns null for corrupted data', () async {
        await prefs.setString('first_check_in_result', 'invalid json');
        expect(repository.getFirstCheckInResult(), isNull);
      });

      test('returns result after saving', () async {
        final result = CheckInResult.now(
          readinessScore: 6,
          emotionDetected: 'steady',
          processingType: 'edge',
          durationMs: 18000,
          coachResponse: 'Steady energy.',
        );

        await repository.saveFirstCheckInResult(result);
        final retrieved = repository.getFirstCheckInResult();

        expect(retrieved, isNotNull);
        expect(retrieved!.readinessScore, equals(6));
      });
    });

    group('markOnboardingComplete', () {
      test('sets the onboarding complete flag', () async {
        await repository.markOnboardingComplete();
        expect(repository.isOnboardingComplete(), isTrue);
      });

      test('persists across repository instances', () async {
        await repository.markOnboardingComplete();

        // Create new repository with same prefs
        final newRepository = GuidedCheckInRepository(prefs);
        expect(newRepository.isOnboardingComplete(), isTrue);
      });
    });

    group('clearFirstCheckIn', () {
      test('clears saved result', () async {
        final result = CheckInResult.now(
          readinessScore: 7,
          emotionDetected: 'calm',
          processingType: 'edge',
          durationMs: 15000,
          coachResponse: 'Test',
        );
        await repository.saveFirstCheckInResult(result);

        await repository.clearFirstCheckIn();

        expect(repository.hasCompletedFirstCheckIn(), isFalse);
        expect(repository.getFirstCheckInResult(), isNull);
      });

      test('also clears onboarding complete flag', () async {
        await repository.markOnboardingComplete();
        await repository.clearFirstCheckIn();

        expect(repository.isOnboardingComplete(), isFalse);
      });
    });
  });
}
