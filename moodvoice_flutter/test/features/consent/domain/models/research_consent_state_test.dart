import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/research_consent_state.dart';

void main() {
  group('ResearchConsentState', () {
    group('construction', () {
      test('creates with default values', () {
        const state = ResearchConsentState();

        expect(state.hasChosen, isFalse);
        expect(state.isOptedIn, isFalse);
        expect(state.isSubmitting, isFalse);
        expect(state.error, isNull);
      });

      test('creates with hasChosen true', () {
        const state = ResearchConsentState(hasChosen: true);

        expect(state.hasChosen, isTrue);
      });

      test('creates with isOptedIn true', () {
        const state = ResearchConsentState(isOptedIn: true);

        expect(state.isOptedIn, isTrue);
      });

      test('creates with submitting state', () {
        const state = ResearchConsentState(isSubmitting: true);

        expect(state.isSubmitting, isTrue);
      });

      test('creates with error', () {
        const state = ResearchConsentState(error: 'Test error');

        expect(state.error, equals('Test error'));
      });
    });

    group('initial factory', () {
      test('creates empty state', () {
        final state = ResearchConsentState.initial();

        expect(state.hasChosen, isFalse);
        expect(state.isOptedIn, isFalse);
        expect(state.isSubmitting, isFalse);
        expect(state.error, isNull);
      });
    });

    group('hasError', () {
      test('returns false when no error', () {
        const state = ResearchConsentState();

        expect(state.hasError, isFalse);
      });

      test('returns true when error exists', () {
        const state = ResearchConsentState(error: 'Test error');

        expect(state.hasError, isTrue);
      });

      test('returns false when error is empty string', () {
        const state = ResearchConsentState(error: '');

        expect(state.hasError, isFalse);
      });
    });

    group('canProceed', () {
      test('returns false when no choice made', () {
        const state = ResearchConsentState();

        expect(state.canProceed, isFalse);
      });

      test('returns true when choice made and not submitting', () {
        const state = ResearchConsentState(hasChosen: true);

        expect(state.canProceed, isTrue);
      });

      test('returns false when submitting even if choice made', () {
        const state = ResearchConsentState(
          hasChosen: true,
          isSubmitting: true,
        );

        expect(state.canProceed, isFalse);
      });

      test('returns true for opted-in choice', () {
        const state = ResearchConsentState(
          hasChosen: true,
          isOptedIn: true,
        );

        expect(state.canProceed, isTrue);
      });

      test('returns true for opted-out choice', () {
        const state = ResearchConsentState(
          hasChosen: true,
          isOptedIn: false,
        );

        expect(state.canProceed, isTrue);
      });
    });

    group('copyWith', () {
      test('copies with new hasChosen', () {
        const original = ResearchConsentState(hasChosen: false);

        final copied = original.copyWith(hasChosen: true);

        expect(copied.hasChosen, isTrue);
      });

      test('copies with new isOptedIn', () {
        const original = ResearchConsentState(isOptedIn: false);

        final copied = original.copyWith(isOptedIn: true);

        expect(copied.isOptedIn, isTrue);
      });

      test('copies with new submitting state', () {
        const original = ResearchConsentState(isSubmitting: false);

        final copied = original.copyWith(isSubmitting: true);

        expect(copied.isSubmitting, isTrue);
      });

      test('copies with new error', () {
        const original = ResearchConsentState();

        final copied = original.copyWith(error: 'New error');

        expect(copied.error, equals('New error'));
      });

      test('preserves unchanged fields', () {
        const original = ResearchConsentState(
          hasChosen: true,
          isOptedIn: true,
          isSubmitting: false,
        );

        final copied = original.copyWith(isSubmitting: true);

        expect(copied.hasChosen, isTrue);
        expect(copied.isOptedIn, isTrue);
        expect(copied.isSubmitting, isTrue);
        expect(copied.error, isNull);
      });

      test('can clear error with clearError', () {
        const original = ResearchConsentState(error: 'Some error');

        final copied = original.copyWith(clearError: true);

        expect(copied.error, isNull);
      });
    });

    group('equality', () {
      test('equal states are equal', () {
        const state1 = ResearchConsentState(
          hasChosen: true,
          isOptedIn: true,
        );
        const state2 = ResearchConsentState(
          hasChosen: true,
          isOptedIn: true,
        );

        expect(state1, equals(state2));
      });

      test('different hasChosen makes states unequal', () {
        const state1 = ResearchConsentState(hasChosen: true);
        const state2 = ResearchConsentState(hasChosen: false);

        expect(state1, isNot(equals(state2)));
      });

      test('different isOptedIn makes states unequal', () {
        const state1 = ResearchConsentState(isOptedIn: true);
        const state2 = ResearchConsentState(isOptedIn: false);

        expect(state1, isNot(equals(state2)));
      });

      test('different submitting state makes states unequal', () {
        const state1 = ResearchConsentState(isSubmitting: true);
        const state2 = ResearchConsentState(isSubmitting: false);

        expect(state1, isNot(equals(state2)));
      });

      test('different error makes states unequal', () {
        const state1 = ResearchConsentState(error: 'Error 1');
        const state2 = ResearchConsentState(error: 'Error 2');

        expect(state1, isNot(equals(state2)));
      });
    });

    group('hashCode', () {
      test('equal states have same hashCode', () {
        const state1 = ResearchConsentState(
          hasChosen: true,
          isOptedIn: true,
        );
        const state2 = ResearchConsentState(
          hasChosen: true,
          isOptedIn: true,
        );

        expect(state1.hashCode, equals(state2.hashCode));
      });
    });

    group('toString', () {
      test('includes hasChosen', () {
        const state = ResearchConsentState(hasChosen: true);

        expect(state.toString(), contains('hasChosen: true'));
      });

      test('includes isOptedIn', () {
        const state = ResearchConsentState(isOptedIn: true);

        expect(state.toString(), contains('isOptedIn: true'));
      });

      test('includes isSubmitting', () {
        const state = ResearchConsentState(isSubmitting: true);

        expect(state.toString(), contains('isSubmitting: true'));
      });
    });
  });
}
