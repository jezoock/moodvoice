import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';

void main() {
  group('OnboardingStep', () {
    test('has correct number of steps', () {
      expect(OnboardingStep.values.length, equals(3));
    });

    test('steps are in correct order', () {
      expect(OnboardingStep.values[0], equals(OnboardingStep.welcome));
      expect(OnboardingStep.values[1], equals(OnboardingStep.voiceExplanation));
      expect(OnboardingStep.values[2], equals(OnboardingStep.processingExplanation));
    });
  });

  group('OnboardingStepExtension', () {
    group('stepNumber', () {
      test('welcome is step 1', () {
        expect(OnboardingStep.welcome.stepNumber, equals(1));
      });

      test('voiceExplanation is step 2', () {
        expect(OnboardingStep.voiceExplanation.stepNumber, equals(2));
      });

      test('processingExplanation is step 3', () {
        expect(OnboardingStep.processingExplanation.stepNumber, equals(3));
      });
    });

    group('totalSteps', () {
      test('returns correct total', () {
        expect(OnboardingStepExtension.totalSteps, equals(3));
      });
    });

    group('next', () {
      test('welcome returns voiceExplanation', () {
        expect(OnboardingStep.welcome.next, equals(OnboardingStep.voiceExplanation));
      });

      test('voiceExplanation returns processingExplanation', () {
        expect(OnboardingStep.voiceExplanation.next, equals(OnboardingStep.processingExplanation));
      });

      test('processingExplanation returns null', () {
        expect(OnboardingStep.processingExplanation.next, isNull);
      });
    });

    group('previous', () {
      test('welcome returns null', () {
        expect(OnboardingStep.welcome.previous, isNull);
      });

      test('voiceExplanation returns welcome', () {
        expect(OnboardingStep.voiceExplanation.previous, equals(OnboardingStep.welcome));
      });

      test('processingExplanation returns voiceExplanation', () {
        expect(OnboardingStep.processingExplanation.previous, equals(OnboardingStep.voiceExplanation));
      });
    });

    group('isFirst', () {
      test('welcome is first', () {
        expect(OnboardingStep.welcome.isFirst, isTrue);
      });

      test('voiceExplanation is not first', () {
        expect(OnboardingStep.voiceExplanation.isFirst, isFalse);
      });

      test('processingExplanation is not first', () {
        expect(OnboardingStep.processingExplanation.isFirst, isFalse);
      });
    });

    group('isLast', () {
      test('welcome is not last', () {
        expect(OnboardingStep.welcome.isLast, isFalse);
      });

      test('voiceExplanation is not last', () {
        expect(OnboardingStep.voiceExplanation.isLast, isFalse);
      });

      test('processingExplanation is last', () {
        expect(OnboardingStep.processingExplanation.isLast, isTrue);
      });
    });

    group('routePath', () {
      test('welcome has correct path', () {
        expect(OnboardingStep.welcome.routePath, equals('/onboarding/welcome'));
      });

      test('voiceExplanation has correct path', () {
        expect(OnboardingStep.voiceExplanation.routePath, equals('/onboarding/voice-analysis'));
      });

      test('processingExplanation has correct path', () {
        expect(OnboardingStep.processingExplanation.routePath, equals('/onboarding/processing'));
      });
    });
  });
}
