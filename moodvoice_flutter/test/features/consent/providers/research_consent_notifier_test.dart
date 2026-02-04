import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/research_consent_state.dart';
import 'package:moodvoice_flutter/features/consent/providers/research_consent_notifier.dart';

void main() {
  group('ResearchConsentNotifier', () {
    late ResearchConsentNotifier notifier;

    setUp(() {
      notifier = ResearchConsentNotifier();
    });

    group('initial state', () {
      test('starts with default values', () {
        expect(notifier.state.hasChosen, isFalse);
        expect(notifier.state.isOptedIn, isFalse);
        expect(notifier.state.isSubmitting, isFalse);
        expect(notifier.state.error, isNull);
      });
    });

    group('optIn', () {
      test('sets hasChosen to true', () {
        notifier.optIn();

        expect(notifier.state.hasChosen, isTrue);
      });

      test('sets isOptedIn to true', () {
        notifier.optIn();

        expect(notifier.state.isOptedIn, isTrue);
      });

      test('clears any existing error', () {
        notifier.setError('Previous error');
        notifier.optIn();

        expect(notifier.state.error, isNull);
      });

      test('can switch from opted-out to opted-in', () {
        notifier.optOut();
        expect(notifier.state.isOptedIn, isFalse);

        notifier.optIn();
        expect(notifier.state.isOptedIn, isTrue);
      });
    });

    group('optOut', () {
      test('sets hasChosen to true', () {
        notifier.optOut();

        expect(notifier.state.hasChosen, isTrue);
      });

      test('sets isOptedIn to false', () {
        notifier.optOut();

        expect(notifier.state.isOptedIn, isFalse);
      });

      test('clears any existing error', () {
        notifier.setError('Previous error');
        notifier.optOut();

        expect(notifier.state.error, isNull);
      });

      test('can switch from opted-in to opted-out', () {
        notifier.optIn();
        expect(notifier.state.isOptedIn, isTrue);

        notifier.optOut();
        expect(notifier.state.isOptedIn, isFalse);
      });
    });

    group('setSubmitting', () {
      test('sets isSubmitting to true', () {
        notifier.setSubmitting(value: true);

        expect(notifier.state.isSubmitting, isTrue);
      });

      test('sets isSubmitting to false', () {
        notifier.setSubmitting(value: true);
        notifier.setSubmitting(value: false);

        expect(notifier.state.isSubmitting, isFalse);
      });

      test('preserves other state when toggling', () {
        notifier.optIn();
        notifier.setSubmitting(value: true);

        expect(notifier.state.hasChosen, isTrue);
        expect(notifier.state.isOptedIn, isTrue);
        expect(notifier.state.isSubmitting, isTrue);
      });
    });

    group('setError', () {
      test('sets error message', () {
        notifier.setError('Test error');

        expect(notifier.state.error, equals('Test error'));
      });

      test('clears error when null passed', () {
        notifier.setError('Test error');
        notifier.setError(null);

        expect(notifier.state.error, isNull);
      });

      test('preserves other state when setting error', () {
        notifier.optIn();
        notifier.setError('Test error');

        expect(notifier.state.hasChosen, isTrue);
        expect(notifier.state.isOptedIn, isTrue);
        expect(notifier.state.error, equals('Test error'));
      });
    });

    group('reset', () {
      test('resets to initial state', () {
        notifier.optIn();
        notifier.setSubmitting(value: true);
        notifier.setError('Test error');
        notifier.reset();

        expect(notifier.state.hasChosen, isFalse);
        expect(notifier.state.isOptedIn, isFalse);
        expect(notifier.state.isSubmitting, isFalse);
        expect(notifier.state.error, isNull);
      });

      test('can optIn again after reset', () {
        notifier.optIn();
        notifier.reset();
        notifier.optIn();

        expect(notifier.state.hasChosen, isTrue);
        expect(notifier.state.isOptedIn, isTrue);
      });
    });

    group('state transitions', () {
      test('full opt-in flow', () {
        // Initial state
        expect(notifier.state.canProceed, isFalse);

        // User opts in
        notifier.optIn();
        expect(notifier.state.canProceed, isTrue);
        expect(notifier.state.isOptedIn, isTrue);

        // Start submitting
        notifier.setSubmitting(value: true);
        expect(notifier.state.canProceed, isFalse);
        expect(notifier.state.isSubmitting, isTrue);

        // Complete submission
        notifier.setSubmitting(value: false);
        expect(notifier.state.canProceed, isTrue);
        expect(notifier.state.isSubmitting, isFalse);
      });

      test('full opt-out flow', () {
        // Initial state
        expect(notifier.state.canProceed, isFalse);

        // User opts out
        notifier.optOut();
        expect(notifier.state.canProceed, isTrue);
        expect(notifier.state.isOptedIn, isFalse);

        // Start submitting
        notifier.setSubmitting(value: true);
        expect(notifier.state.canProceed, isFalse);

        // Complete submission
        notifier.setSubmitting(value: false);
        expect(notifier.state.canProceed, isTrue);
      });

      test('error during submission flow', () {
        notifier.optIn();
        notifier.setSubmitting(value: true);
        notifier.setError('Network error');
        notifier.setSubmitting(value: false);

        expect(notifier.state.error, equals('Network error'));
        expect(notifier.state.hasChosen, isTrue);
        expect(notifier.state.canProceed, isTrue);
      });

      test('changing choice clears error', () {
        notifier.optIn();
        notifier.setError('Some error');
        notifier.optOut();

        expect(notifier.state.error, isNull);
        expect(notifier.state.isOptedIn, isFalse);
      });
    });
  });
}
