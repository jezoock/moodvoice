import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_circle_setup_state.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';

void main() {
  group('TrustedCircleSetupState', () {
    group('constructor', () {
      test('creates state with default values', () {
        const state = TrustedCircleSetupState();

        expect(state.contacts, isEmpty);
        expect(state.isComplete, isFalse);
        expect(state.isSkipped, isFalse);
        expect(state.isSubmitting, isFalse);
        expect(state.error, isNull);
      });

      test('creates state with custom values', () {
        final contacts = [
          TrustedContact.create(
            name: 'Test',
            phoneNumber: '+15551234567',
            relationship: 'Family',
          ),
        ];

        final state = TrustedCircleSetupState(
          contacts: contacts,
          isComplete: true,
          isSubmitting: true,
          error: 'Test error',
        );

        expect(state.contacts, equals(contacts));
        expect(state.isComplete, isTrue);
        expect(state.isSkipped, isFalse);
        expect(state.isSubmitting, isTrue);
        expect(state.error, equals('Test error'));
      });
    });

    group('canProceed', () {
      test('returns false when empty and not skipped', () {
        const state = TrustedCircleSetupState();
        expect(state.canProceed, isFalse);
      });

      test('returns true when has contacts and not submitting', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          ],
        );
        expect(state.canProceed, isTrue);
      });

      test('returns true when skipped', () {
        const state = TrustedCircleSetupState(isSkipped: true);
        expect(state.canProceed, isTrue);
      });

      test('returns false when submitting', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          ],
          isSubmitting: true,
        );
        expect(state.canProceed, isFalse);
      });

      test('returns false when already complete', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          ],
          isComplete: true,
        );
        expect(state.canProceed, isFalse);
      });
    });

    group('canAddContact', () {
      test('returns true when empty', () {
        const state = TrustedCircleSetupState();
        expect(state.canAddContact, isTrue);
      });

      test('returns true when has 1 contact', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          ],
        );
        expect(state.canAddContact, isTrue);
      });

      test('returns true when has 2 contacts', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test 1',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
            TrustedContact.create(
              name: 'Test 2',
              phoneNumber: '+15557654321',
              relationship: 'Friend',
            ),
          ],
        );
        expect(state.canAddContact, isTrue);
      });

      test('returns false when has 3 contacts (max)', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test 1',
              phoneNumber: '+15551111111',
              relationship: 'Family',
            ),
            TrustedContact.create(
              name: 'Test 2',
              phoneNumber: '+15552222222',
              relationship: 'Friend',
            ),
            TrustedContact.create(
              name: 'Test 3',
              phoneNumber: '+15553333333',
              relationship: 'Partner',
            ),
          ],
        );
        expect(state.canAddContact, isFalse);
      });
    });

    group('isEmpty', () {
      test('returns true when no contacts', () {
        const state = TrustedCircleSetupState();
        expect(state.isEmpty, isTrue);
      });

      test('returns false when has contacts', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          ],
        );
        expect(state.isEmpty, isFalse);
      });
    });

    group('contactCount', () {
      test('returns 0 when empty', () {
        const state = TrustedCircleSetupState();
        expect(state.contactCount, equals(0));
      });

      test('returns correct count', () {
        final state = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Test 1',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
            TrustedContact.create(
              name: 'Test 2',
              phoneNumber: '+15557654321',
              relationship: 'Friend',
            ),
          ],
        );
        expect(state.contactCount, equals(2));
      });
    });

    group('copyWith', () {
      late TrustedCircleSetupState original;

      setUp(() {
        original = TrustedCircleSetupState(
          contacts: [
            TrustedContact.create(
              name: 'Original',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          ],
          error: 'Original error',
        );
      });

      test('copies all fields when none specified', () {
        final copy = original.copyWith();
        expect(copy.contacts, equals(original.contacts));
        expect(copy.isComplete, equals(original.isComplete));
        expect(copy.isSkipped, equals(original.isSkipped));
        expect(copy.isSubmitting, equals(original.isSubmitting));
        expect(copy.error, equals(original.error));
      });

      test('updates contacts only', () {
        final newContacts = [
          TrustedContact.create(
            name: 'New',
            phoneNumber: '+15559999999',
            relationship: 'Friend',
          ),
        ];
        final copy = original.copyWith(contacts: newContacts);
        expect(copy.contacts, equals(newContacts));
        expect(copy.isComplete, equals(original.isComplete));
      });

      test('updates isComplete only', () {
        final copy = original.copyWith(isComplete: true);
        expect(copy.isComplete, isTrue);
        expect(copy.contacts, equals(original.contacts));
      });

      test('clears error when clearError is true', () {
        final copy = original.copyWith(clearError: true);
        expect(copy.error, isNull);
      });

      test('keeps error when clearError is false', () {
        final copy = original.copyWith(error: 'New error');
        expect(copy.error, equals('New error'));
      });
    });

    group('equality', () {
      test('equal states are equal', () {
        const state1 = TrustedCircleSetupState(
          isSkipped: true,
        );
        const state2 = TrustedCircleSetupState(
          isSkipped: true,
        );

        expect(state1, equals(state2));
        expect(state1.hashCode, equals(state2.hashCode));
      });

      test('different states are not equal', () {
        const state1 = TrustedCircleSetupState(isSkipped: true);
        const state2 = TrustedCircleSetupState();

        expect(state1, isNot(equals(state2)));
      });
    });

    group('toString', () {
      test('includes relevant information', () {
        const state = TrustedCircleSetupState(
          isComplete: true,
          isSubmitting: true,
          error: 'Test error',
        );

        final string = state.toString();

        expect(string, contains('TrustedCircleSetupState'));
        expect(string, contains('isComplete: true'));
        expect(string, contains('isSkipped: false'));
        expect(string, contains('isSubmitting: true'));
        expect(string, contains('error: Test error'));
      });
    });
  });
}
