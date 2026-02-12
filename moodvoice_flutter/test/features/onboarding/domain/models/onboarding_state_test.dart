import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_state.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';

void main() {
  group('OnboardingProgress', () {
    group('initial factory', () {
      test('starts at welcome step', () {
        final progress = OnboardingProgress.initial();
        expect(progress.currentStep, equals(OnboardingStep.welcome));
      });

      test('has no completed steps', () {
        final progress = OnboardingProgress.initial();
        expect(progress.completedSteps, isEmpty);
      });

      test('has not viewed current step', () {
        final progress = OnboardingProgress.initial();
        expect(progress.hasViewedCurrentStep, isFalse);
      });
    });

    group('canProceed', () {
      test('returns false when step not viewed', () {
        final progress = OnboardingProgress.initial();
        expect(progress.canProceed, isFalse);
      });

      test('returns true when step viewed', () {
        final progress = OnboardingProgress.initial().copyWith(
          hasViewedCurrentStep: true,
        );
        expect(progress.canProceed, isTrue);
      });
    });

    group('isComplete', () {
      test('returns false when not all steps completed', () {
        final progress = OnboardingProgress.initial();
        expect(progress.isComplete, isFalse);
      });

      test('returns true when all steps completed', () {
        const progress = OnboardingProgress(
          currentStep: OnboardingStep.processingExplanation,
          completedSteps: {
            OnboardingStep.welcome,
            OnboardingStep.voiceExplanation,
            OnboardingStep.processingExplanation,
          },
          hasViewedCurrentStep: true,
        );
        expect(progress.isComplete, isTrue);
      });
    });

    group('canGoBack', () {
      test('returns false on first step', () {
        final progress = OnboardingProgress.initial();
        expect(progress.canGoBack, isFalse);
      });

      test('returns true on second step', () {
        final progress = OnboardingProgress.initial().copyWith(
          currentStep: OnboardingStep.voiceExplanation,
        );
        expect(progress.canGoBack, isTrue);
      });

      test('returns true on third step', () {
        final progress = OnboardingProgress.initial().copyWith(
          currentStep: OnboardingStep.processingExplanation,
        );
        expect(progress.canGoBack, isTrue);
      });
    });

    group('isLastStep', () {
      test('returns false on welcome', () {
        final progress = OnboardingProgress.initial();
        expect(progress.isLastStep, isFalse);
      });

      test('returns true on processingExplanation', () {
        final progress = OnboardingProgress.initial().copyWith(
          currentStep: OnboardingStep.processingExplanation,
        );
        expect(progress.isLastStep, isTrue);
      });
    });

    group('nextStep', () {
      test('returns voiceExplanation from welcome', () {
        final progress = OnboardingProgress.initial();
        expect(progress.nextStep, equals(OnboardingStep.voiceExplanation));
      });

      test('returns null from last step', () {
        final progress = OnboardingProgress.initial().copyWith(
          currentStep: OnboardingStep.processingExplanation,
        );
        expect(progress.nextStep, isNull);
      });
    });

    group('previousStep', () {
      test('returns null from first step', () {
        final progress = OnboardingProgress.initial();
        expect(progress.previousStep, isNull);
      });

      test('returns welcome from voiceExplanation', () {
        final progress = OnboardingProgress.initial().copyWith(
          currentStep: OnboardingStep.voiceExplanation,
        );
        expect(progress.previousStep, equals(OnboardingStep.welcome));
      });
    });

    group('copyWith', () {
      test('creates copy with modified currentStep', () {
        final original = OnboardingProgress.initial();
        final copy =
            original.copyWith(currentStep: OnboardingStep.voiceExplanation);

        expect(copy.currentStep, equals(OnboardingStep.voiceExplanation));
        expect(copy.completedSteps, equals(original.completedSteps));
        expect(
          copy.hasViewedCurrentStep,
          equals(original.hasViewedCurrentStep),
        );
      });

      test('creates copy with modified completedSteps', () {
        final original = OnboardingProgress.initial();
        final copy =
            original.copyWith(completedSteps: {OnboardingStep.welcome});

        expect(copy.currentStep, equals(original.currentStep));
        expect(copy.completedSteps, equals({OnboardingStep.welcome}));
      });

      test('creates copy with modified hasViewedCurrentStep', () {
        final original = OnboardingProgress.initial();
        final copy = original.copyWith(hasViewedCurrentStep: true);

        expect(copy.hasViewedCurrentStep, isTrue);
      });
    });

    group('equality', () {
      test('equal instances are equal', () {
        final a = OnboardingProgress.initial();
        final b = OnboardingProgress.initial();
        expect(a, equals(b));
      });

      test('different currentStep makes unequal', () {
        final a = OnboardingProgress.initial();
        final b = a.copyWith(currentStep: OnboardingStep.voiceExplanation);
        expect(a, isNot(equals(b)));
      });

      test('different hasViewedCurrentStep makes unequal', () {
        final a = OnboardingProgress.initial();
        final b = a.copyWith(hasViewedCurrentStep: true);
        expect(a, isNot(equals(b)));
      });
    });
  });
}
