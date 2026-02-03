import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:moodvoice_flutter/features/onboarding/providers/onboarding_completion_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OnboardingCompletionProvider', () {
    late ProviderContainer container;
    late OnboardingRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      repository = OnboardingRepository(prefs);

      container = ProviderContainer(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repository),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    group('isWelcomeFlowCompleteProvider', () {
      test('returns false initially', () async {
        final isComplete = container.read(isWelcomeFlowCompleteProvider);
        expect(isComplete, isFalse);
      });

      test('returns true after marking complete', () async {
        await repository.markWelcomeFlowComplete();
        // Need to rebuild the container to get fresh state
        container.dispose();
        final prefs = await SharedPreferences.getInstance();
        final newRepo = OnboardingRepository(prefs);
        final newContainer = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(newRepo),
          ],
        );

        final isComplete = newContainer.read(isWelcomeFlowCompleteProvider);
        expect(isComplete, isTrue);

        newContainer.dispose();
      });
    });

    group('markWelcomeFlowCompleteProvider', () {
      test('marks welcome flow as complete', () async {
        await container.read(markWelcomeFlowCompleteProvider.future);

        // Verify by reading directly from repository
        expect(repository.isWelcomeFlowComplete, isTrue);
      });
    });

    group('resetOnboardingProvider', () {
      test('resets welcome flow completion', () async {
        // First complete, then reset
        await repository.markWelcomeFlowComplete();
        expect(repository.isWelcomeFlowComplete, isTrue);

        await container.read(resetOnboardingProvider.future);

        expect(repository.isWelcomeFlowComplete, isFalse);
      });
    });
  });
}
