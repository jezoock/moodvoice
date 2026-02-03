import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OnboardingRepository', () {
    late OnboardingRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      repository = OnboardingRepository(prefs);
    });

    group('isWelcomeFlowComplete', () {
      test('returns false by default', () {
        expect(repository.isWelcomeFlowComplete, isFalse);
      });

      test('returns true after marking complete', () async {
        await repository.markWelcomeFlowComplete();
        expect(repository.isWelcomeFlowComplete, isTrue);
      });
    });

    group('markWelcomeFlowComplete', () {
      test('persists completion status', () async {
        expect(repository.isWelcomeFlowComplete, isFalse);
        await repository.markWelcomeFlowComplete();
        expect(repository.isWelcomeFlowComplete, isTrue);
      });
    });

    group('resetProgress', () {
      test('clears completion status', () async {
        await repository.markWelcomeFlowComplete();
        expect(repository.isWelcomeFlowComplete, isTrue);

        await repository.resetProgress();
        expect(repository.isWelcomeFlowComplete, isFalse);
      });
    });

    group('persistence', () {
      test('completion survives repository recreation', () async {
        await repository.markWelcomeFlowComplete();

        // Recreate repository with same SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        final newRepository = OnboardingRepository(prefs);

        expect(newRepository.isWelcomeFlowComplete, isTrue);
      });
    });
  });
}
