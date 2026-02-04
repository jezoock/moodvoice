import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_notifier.dart';

void main() {
  group('ConsentNotifier', () {
    late ConsentNotifier notifier;

    setUp(() {
      notifier = ConsentNotifier();
    });

    group('initial state', () {
      test('starts with empty state', () {
        expect(notifier.state.selectedPreference, isNull);
        expect(notifier.state.isCheckboxChecked, isFalse);
        expect(notifier.state.isSubmitting, isFalse);
        expect(notifier.state.error, isNull);
      });

      test('canProceed is false initially', () {
        expect(notifier.state.canProceed, isFalse);
      });
    });

    group('selectEdge', () {
      test('sets preference to edge', () {
        notifier.selectEdge();
        expect(notifier.state.selectedPreference, ProcessingPreference.edge);
      });

      test('clears any previous selection', () {
        notifier.selectCloud();
        notifier.selectEdge();
        expect(notifier.state.selectedPreference, ProcessingPreference.edge);
      });

      test('preserves checkbox state', () {
        notifier.toggleCheckbox();
        notifier.selectEdge();
        expect(notifier.state.isCheckboxChecked, isTrue);
      });
    });

    group('selectCloud', () {
      test('sets preference to cloud', () {
        notifier.selectCloud();
        expect(notifier.state.selectedPreference, ProcessingPreference.cloud);
      });

      test('clears any previous selection', () {
        notifier.selectEdge();
        notifier.selectCloud();
        expect(notifier.state.selectedPreference, ProcessingPreference.cloud);
      });

      test('preserves checkbox state', () {
        notifier.toggleCheckbox();
        notifier.selectCloud();
        expect(notifier.state.isCheckboxChecked, isTrue);
      });
    });

    group('toggleCheckbox', () {
      test('toggles from false to true', () {
        notifier.toggleCheckbox();
        expect(notifier.state.isCheckboxChecked, isTrue);
      });

      test('toggles from true to false', () {
        notifier.toggleCheckbox();
        notifier.toggleCheckbox();
        expect(notifier.state.isCheckboxChecked, isFalse);
      });

      test('preserves preference selection', () {
        notifier.selectEdge();
        notifier.toggleCheckbox();
        expect(notifier.state.selectedPreference, ProcessingPreference.edge);
      });
    });

    group('reset', () {
      test('clears preference selection', () {
        notifier.selectEdge();
        notifier.reset();
        expect(notifier.state.selectedPreference, isNull);
      });

      test('clears checkbox state', () {
        notifier.toggleCheckbox();
        notifier.reset();
        expect(notifier.state.isCheckboxChecked, isFalse);
      });

      test('clears submitting state', () {
        notifier.setSubmitting(value: true);
        notifier.reset();
        expect(notifier.state.isSubmitting, isFalse);
      });

      test('clears error', () {
        notifier.setError('test error');
        notifier.reset();
        expect(notifier.state.error, isNull);
      });
    });

    group('canProceed', () {
      test('false when only preference selected', () {
        notifier.selectEdge();
        expect(notifier.state.canProceed, isFalse);
      });

      test('false when only checkbox checked', () {
        notifier.toggleCheckbox();
        expect(notifier.state.canProceed, isFalse);
      });

      test('true when preference AND checkbox selected', () {
        notifier.selectEdge();
        notifier.toggleCheckbox();
        expect(notifier.state.canProceed, isTrue);
      });

      test('true with cloud preference AND checkbox', () {
        notifier.selectCloud();
        notifier.toggleCheckbox();
        expect(notifier.state.canProceed, isTrue);
      });

      test('false when submitting', () {
        notifier.selectEdge();
        notifier.toggleCheckbox();
        notifier.setSubmitting(value: true);
        expect(notifier.state.canProceed, isFalse);
      });
    });

    group('setSubmitting', () {
      test('sets submitting to true', () {
        notifier.setSubmitting(value: true);
        expect(notifier.state.isSubmitting, isTrue);
      });

      test('sets submitting to false', () {
        notifier.setSubmitting(value: true);
        notifier.setSubmitting(value: false);
        expect(notifier.state.isSubmitting, isFalse);
      });
    });

    group('setError', () {
      test('sets error message', () {
        notifier.setError('Test error');
        expect(notifier.state.error, 'Test error');
      });

      test('clears error when set to null', () {
        notifier.setError('Test error');
        notifier.setError(null);
        expect(notifier.state.error, isNull);
      });
    });
  });
}
