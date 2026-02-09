import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_state.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';
import 'package:moodvoice_flutter/features/onboarding/providers/onboarding_providers.dart';

void main() {
  group('OnboardingNotifier', () {
    late ProviderContainer container;
    late OnboardingNotifier notifier;

    setUp(() {
      container = ProviderContainer();
      notifier = container.read(onboardingNotifierProvider.notifier);
    });

    tearDown(() {
      container.dispose();
    });

    group('initial state', () {
      test('starts at welcome step', () {
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.welcome));
      });

      test('has no completed steps initially', () {
        final state = container.read(onboardingNotifierProvider);
        expect(state.completedSteps, isEmpty);
      });

      test('has not viewed current step initially', () {
        final state = container.read(onboardingNotifierProvider);
        expect(state.hasViewedCurrentStep, isFalse);
      });
    });

    group('markStepViewed', () {
      test('marks current step as viewed', () {
        notifier.markStepViewed();
        final state = container.read(onboardingNotifierProvider);
        expect(state.hasViewedCurrentStep, isTrue);
      });
    });

    group('completeStep', () {
      test('adds step to completed steps', () {
        notifier.completeStep(OnboardingStep.welcome);
        final state = container.read(onboardingNotifierProvider);
        expect(state.completedSteps, contains(OnboardingStep.welcome));
      });

      test('moves to next step', () {
        notifier.completeStep(OnboardingStep.welcome);
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.voiceExplanation));
      });

      test('resets hasViewedCurrentStep when moving to next step', () {
        notifier.markStepViewed();
        notifier.completeStep(OnboardingStep.welcome);
        final state = container.read(onboardingNotifierProvider);
        expect(state.hasViewedCurrentStep, isFalse);
      });

      test('stays on last step when completing it', () {
        notifier.completeStep(OnboardingStep.welcome);
        notifier.completeStep(OnboardingStep.voiceExplanation);
        notifier.completeStep(OnboardingStep.processingExplanation);
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.processingExplanation));
      });
    });

    group('goToPreviousStep', () {
      test('moves to previous step', () {
        notifier.completeStep(OnboardingStep.welcome);
        notifier.goToPreviousStep();
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.welcome));
      });

      test('does nothing on first step', () {
        notifier.goToPreviousStep();
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.welcome));
      });

      test('marks step as viewed when going back', () {
        notifier.completeStep(OnboardingStep.welcome);
        notifier.goToPreviousStep();
        final state = container.read(onboardingNotifierProvider);
        expect(state.hasViewedCurrentStep, isTrue);
      });
    });

    group('goToStep', () {
      test('navigates to specified step', () {
        notifier.goToStep(OnboardingStep.voiceExplanation);
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.voiceExplanation));
      });
    });

    group('reset', () {
      test('returns to initial state', () {
        notifier.completeStep(OnboardingStep.welcome);
        notifier.markStepViewed();
        notifier.reset();
        final state = container.read(onboardingNotifierProvider);
        expect(state.currentStep, equals(OnboardingStep.welcome));
        expect(state.completedSteps, isEmpty);
        expect(state.hasViewedCurrentStep, isFalse);
      });
    });
  });

  group('onboardingProgressProvider', () {
    test('returns current progress state', () {
      final container = ProviderContainer();
      final progress = container.read(onboardingProgressProvider);
      expect(progress, isA<OnboardingProgress>());
      container.dispose();
    });
  });

  group('isOnboardingCompleteProvider', () {
    test('returns false when not all steps completed', () {
      final container = ProviderContainer();
      final isComplete = container.read(isOnboardingCompleteProvider);
      expect(isComplete, isFalse);
      container.dispose();
    });

    test('returns true when all steps completed', () {
      final container = ProviderContainer();
      final notifier = container.read(onboardingNotifierProvider.notifier);
      notifier.completeStep(OnboardingStep.welcome);
      notifier.completeStep(OnboardingStep.voiceExplanation);
      notifier.completeStep(OnboardingStep.processingExplanation);
      final isComplete = container.read(isOnboardingCompleteProvider);
      expect(isComplete, isTrue);
      container.dispose();
    });
  });
}
