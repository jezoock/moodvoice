import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_state.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

void main() {
  group('ConsentState', () {
    group('construction', () {
      test('creates with default values', () {
        const state = ConsentState();

        expect(state.selectedPreference, isNull);
        expect(state.isCheckboxChecked, isFalse);
        expect(state.isSubmitting, isFalse);
        expect(state.error, isNull);
      });

      test('creates with edge preference', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        expect(state.selectedPreference, equals(ProcessingPreference.edge));
      });

      test('creates with cloud preference', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.cloud,
        );

        expect(state.selectedPreference, equals(ProcessingPreference.cloud));
      });

      test('creates with checkbox checked', () {
        const state = ConsentState(isCheckboxChecked: true);

        expect(state.isCheckboxChecked, isTrue);
      });

      test('creates with submitting state', () {
        const state = ConsentState(isSubmitting: true);

        expect(state.isSubmitting, isTrue);
      });

      test('creates with error', () {
        const state = ConsentState(error: 'Test error');

        expect(state.error, equals('Test error'));
      });
    });

    group('initial factory', () {
      test('creates empty state', () {
        final state = ConsentState.initial();

        expect(state.selectedPreference, isNull);
        expect(state.isCheckboxChecked, isFalse);
        expect(state.isSubmitting, isFalse);
        expect(state.error, isNull);
      });
    });

    group('canProceed', () {
      test('returns false when nothing selected', () {
        const state = ConsentState();

        expect(state.canProceed, isFalse);
      });

      test('returns false when only preference selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        expect(state.canProceed, isFalse);
      });

      test('returns false when only checkbox checked', () {
        const state = ConsentState(isCheckboxChecked: true);

        expect(state.canProceed, isFalse);
      });

      test('returns true when preference selected AND checkbox checked', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
        );

        expect(state.canProceed, isTrue);
      });

      test('returns false when submitting even if conditions met', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
          isSubmitting: true,
        );

        expect(state.canProceed, isFalse);
      });

      test('works with cloud preference', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.cloud,
          isCheckboxChecked: true,
        );

        expect(state.canProceed, isTrue);
      });
    });

    group('hasSelection', () {
      test('returns false when no preference', () {
        const state = ConsentState();

        expect(state.hasSelection, isFalse);
      });

      test('returns true when edge selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        expect(state.hasSelection, isTrue);
      });

      test('returns true when cloud selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.cloud,
        );

        expect(state.hasSelection, isTrue);
      });
    });

    group('isEdgeSelected', () {
      test('returns false when no preference', () {
        const state = ConsentState();

        expect(state.isEdgeSelected, isFalse);
      });

      test('returns true when edge selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        expect(state.isEdgeSelected, isTrue);
      });

      test('returns false when cloud selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.cloud,
        );

        expect(state.isEdgeSelected, isFalse);
      });
    });

    group('isCloudSelected', () {
      test('returns false when no preference', () {
        const state = ConsentState();

        expect(state.isCloudSelected, isFalse);
      });

      test('returns false when edge selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        expect(state.isCloudSelected, isFalse);
      });

      test('returns true when cloud selected', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.cloud,
        );

        expect(state.isCloudSelected, isTrue);
      });
    });

    group('hasError', () {
      test('returns false when no error', () {
        const state = ConsentState();

        expect(state.hasError, isFalse);
      });

      test('returns true when error exists', () {
        const state = ConsentState(error: 'Test error');

        expect(state.hasError, isTrue);
      });

      test('returns false when error is empty string', () {
        const state = ConsentState(error: '');

        expect(state.hasError, isFalse);
      });
    });

    group('copyWith', () {
      test('copies with new preference', () {
        const original = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        final copied = original.copyWith(
          selectedPreference: ProcessingPreference.cloud,
        );

        expect(copied.selectedPreference, equals(ProcessingPreference.cloud));
      });

      test('copies with new checkbox state', () {
        const original = ConsentState(isCheckboxChecked: false);

        final copied = original.copyWith(isCheckboxChecked: true);

        expect(copied.isCheckboxChecked, isTrue);
      });

      test('copies with new submitting state', () {
        const original = ConsentState(isSubmitting: false);

        final copied = original.copyWith(isSubmitting: true);

        expect(copied.isSubmitting, isTrue);
      });

      test('copies with new error', () {
        const original = ConsentState();

        final copied = original.copyWith(error: 'New error');

        expect(copied.error, equals('New error'));
      });

      test('preserves unchanged fields', () {
        const original = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
          isSubmitting: false,
          error: null,
        );

        final copied = original.copyWith(isSubmitting: true);

        expect(copied.selectedPreference, equals(ProcessingPreference.edge));
        expect(copied.isCheckboxChecked, isTrue);
        expect(copied.isSubmitting, isTrue);
        expect(copied.error, isNull);
      });

      test('can clear preference with clearPreference', () {
        const original = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        final copied = original.copyWith(clearPreference: true);

        expect(copied.selectedPreference, isNull);
      });

      test('can clear error with clearError', () {
        const original = ConsentState(error: 'Some error');

        final copied = original.copyWith(clearError: true);

        expect(copied.error, isNull);
      });
    });

    group('equality', () {
      test('equal states are equal', () {
        const state1 = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
        );
        const state2 = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
        );

        expect(state1, equals(state2));
      });

      test('different preference makes states unequal', () {
        const state1 = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );
        const state2 = ConsentState(
          selectedPreference: ProcessingPreference.cloud,
        );

        expect(state1, isNot(equals(state2)));
      });

      test('different checkbox state makes states unequal', () {
        const state1 = ConsentState(isCheckboxChecked: true);
        const state2 = ConsentState(isCheckboxChecked: false);

        expect(state1, isNot(equals(state2)));
      });
    });

    group('hashCode', () {
      test('equal states have same hashCode', () {
        const state1 = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
        );
        const state2 = ConsentState(
          selectedPreference: ProcessingPreference.edge,
          isCheckboxChecked: true,
        );

        expect(state1.hashCode, equals(state2.hashCode));
      });
    });

    group('toString', () {
      test('includes preference', () {
        const state = ConsentState(
          selectedPreference: ProcessingPreference.edge,
        );

        expect(state.toString(), contains('edge'));
      });

      test('includes checkbox state', () {
        const state = ConsentState(isCheckboxChecked: true);

        expect(state.toString(), contains('isCheckboxChecked'));
      });
    });
  });
}
