import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_circle_setup_state.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:moodvoice_flutter/features/trusted_circle/providers/trusted_circle_setup_notifier.dart';

void main() {
  group('TrustedCircleSetupNotifier', () {
    late TrustedCircleSetupNotifier notifier;

    setUp(() {
      notifier = TrustedCircleSetupNotifier();
    });

    group('initial state', () {
      test('starts with empty state', () {
        expect(notifier.state, equals(const TrustedCircleSetupState()));
        expect(notifier.state.contacts, isEmpty);
        expect(notifier.state.isComplete, isFalse);
        expect(notifier.state.isSkipped, isFalse);
        expect(notifier.state.isSubmitting, isFalse);
        expect(notifier.state.error, isNull);
      });
    });

    group('addContact', () {
      test('adds contact to empty list', () {
        final contact = TrustedContact.create(
          name: 'Test User',
          phoneNumber: '+15551234567',
          relationship: 'Family',
        );

        final result = notifier.addContact(contact);

        expect(result, isTrue);
        expect(notifier.state.contacts.length, equals(1));
        expect(notifier.state.contacts.first, equals(contact));
      });

      test('adds contact to existing list', () {
        final contact1 = TrustedContact.create(
          name: 'User 1',
          phoneNumber: '+15551111111',
          relationship: 'Family',
        );
        final contact2 = TrustedContact.create(
          name: 'User 2',
          phoneNumber: '+15552222222',
          relationship: 'Friend',
        );

        notifier.addContact(contact1);
        final result = notifier.addContact(contact2);

        expect(result, isTrue);
        expect(notifier.state.contacts.length, equals(2));
      });

      test('returns false when max contacts reached', () {
        // Add 3 contacts (max)
        for (var i = 1; i <= 3; i++) {
          notifier.addContact(
            TrustedContact.create(
              name: 'User $i',
              phoneNumber: '+1555000000$i',
              relationship: 'Family',
            ),
          );
        }

        final extraContact = TrustedContact.create(
          name: 'Extra User',
          phoneNumber: '+15554444444',
          relationship: 'Other',
        );

        final result = notifier.addContact(extraContact);

        expect(result, isFalse);
        expect(notifier.state.contacts.length, equals(3));
      });

      test('clears isSkipped when adding contact', () {
        notifier.skip();
        expect(notifier.state.isSkipped, isTrue);

        final contact = TrustedContact.create(
          name: 'Test',
          phoneNumber: '+15551234567',
          relationship: 'Family',
        );
        notifier.addContact(contact);

        expect(notifier.state.isSkipped, isFalse);
      });

      test('clears error when adding contact', () {
        notifier.setError('Some error');
        expect(notifier.state.error, isNotNull);

        final contact = TrustedContact.create(
          name: 'Test',
          phoneNumber: '+15551234567',
          relationship: 'Family',
        );
        notifier.addContact(contact);

        expect(notifier.state.error, isNull);
      });
    });

    group('updateContact', () {
      late TrustedContact original;

      setUp(() {
        original = TrustedContact.create(
          name: 'Original Name',
          phoneNumber: '+15551234567',
          relationship: 'Family',
        );
        notifier.addContact(original);
      });

      test('updates contact at valid index', () {
        final updated = original.copyWith(name: 'Updated Name');
        notifier.updateContact(0, updated);

        expect(notifier.state.contacts[0].name, equals('Updated Name'));
      });

      test('does nothing for negative index', () {
        final updated = original.copyWith(name: 'Updated Name');
        notifier.updateContact(-1, updated);

        expect(notifier.state.contacts[0].name, equals('Original Name'));
      });

      test('does nothing for out of bounds index', () {
        final updated = original.copyWith(name: 'Updated Name');
        notifier.updateContact(5, updated);

        expect(notifier.state.contacts[0].name, equals('Original Name'));
      });

      test('clears error when updating', () {
        notifier.setError('Some error');
        final updated = original.copyWith(name: 'Updated');
        notifier.updateContact(0, updated);

        expect(notifier.state.error, isNull);
      });
    });

    group('updateContactById', () {
      late TrustedContact contact1;
      late TrustedContact contact2;

      setUp(() {
        contact1 = TrustedContact.create(
          name: 'Contact 1',
          phoneNumber: '+15551111111',
          relationship: 'Family',
        );
        contact2 = TrustedContact.create(
          name: 'Contact 2',
          phoneNumber: '+15552222222',
          relationship: 'Friend',
        );
        notifier
          ..addContact(contact1)
          ..addContact(contact2);
      });

      test('updates contact by ID', () {
        final updated = contact2.copyWith(name: 'Updated Contact 2');
        notifier.updateContactById(contact2.id, updated);

        expect(notifier.state.contacts[1].name, equals('Updated Contact 2'));
        expect(notifier.state.contacts[0].name, equals('Contact 1'));
      });

      test('does nothing for non-existent ID', () {
        final updated = contact1.copyWith(name: 'Updated');
        notifier.updateContactById('non-existent-id', updated);

        expect(notifier.state.contacts[0].name, equals('Contact 1'));
      });
    });

    group('removeContact', () {
      setUp(() {
        notifier
          ..addContact(
            TrustedContact.create(
              name: 'Contact 1',
              phoneNumber: '+15551111111',
              relationship: 'Family',
            ),
          )
          ..addContact(
            TrustedContact.create(
              name: 'Contact 2',
              phoneNumber: '+15552222222',
              relationship: 'Friend',
            ),
          );
      });

      test('removes contact at valid index', () {
        notifier.removeContact(0);

        expect(notifier.state.contacts.length, equals(1));
        expect(notifier.state.contacts[0].name, equals('Contact 2'));
      });

      test('does nothing for negative index', () {
        notifier.removeContact(-1);
        expect(notifier.state.contacts.length, equals(2));
      });

      test('does nothing for out of bounds index', () {
        notifier.removeContact(5);
        expect(notifier.state.contacts.length, equals(2));
      });

      test('clears error when removing', () {
        notifier.setError('Some error');
        notifier.removeContact(0);

        expect(notifier.state.error, isNull);
      });
    });

    group('removeContactById', () {
      late TrustedContact contact1;
      late TrustedContact contact2;

      setUp(() {
        contact1 = TrustedContact.create(
          name: 'Contact 1',
          phoneNumber: '+15551111111',
          relationship: 'Family',
        );
        contact2 = TrustedContact.create(
          name: 'Contact 2',
          phoneNumber: '+15552222222',
          relationship: 'Friend',
        );
        notifier
          ..addContact(contact1)
          ..addContact(contact2);
      });

      test('removes contact by ID', () {
        notifier.removeContactById(contact1.id);

        expect(notifier.state.contacts.length, equals(1));
        expect(notifier.state.contacts[0].id, equals(contact2.id));
      });

      test('does nothing for non-existent ID', () {
        notifier.removeContactById('non-existent-id');
        expect(notifier.state.contacts.length, equals(2));
      });
    });

    group('skip', () {
      test('sets isSkipped to true', () {
        notifier.skip();
        expect(notifier.state.isSkipped, isTrue);
      });

      test('clears error', () {
        notifier
          ..setError('Some error')
          ..skip();
        expect(notifier.state.error, isNull);
      });
    });

    group('setSubmitting', () {
      test('sets isSubmitting to true', () {
        notifier.setSubmitting(value: true);
        expect(notifier.state.isSubmitting, isTrue);
      });

      test('sets isSubmitting to false', () {
        notifier
          ..setSubmitting(value: true)
          ..setSubmitting(value: false);
        expect(notifier.state.isSubmitting, isFalse);
      });
    });

    group('setError', () {
      test('sets error message', () {
        notifier.setError('Test error message');
        expect(notifier.state.error, equals('Test error message'));
      });

      test('clears error when null', () {
        notifier
          ..setError('Some error')
          ..setError(null);
        expect(notifier.state.error, isNull);
      });
    });

    group('markComplete', () {
      test('sets isComplete to true', () {
        notifier.markComplete();
        expect(notifier.state.isComplete, isTrue);
      });

      test('sets isSubmitting to false', () {
        notifier
          ..setSubmitting(value: true)
          ..markComplete();
        expect(notifier.state.isSubmitting, isFalse);
      });

      test('clears error', () {
        notifier
          ..setError('Some error')
          ..markComplete();
        expect(notifier.state.error, isNull);
      });
    });

    group('reset', () {
      test('resets to initial state', () {
        // Set up various state
        notifier
          ..addContact(
            TrustedContact.create(
              name: 'Test',
              phoneNumber: '+15551234567',
              relationship: 'Family',
            ),
          )
          ..setSubmitting(value: true)
          ..setError('Error')
          ..markComplete();

        // Reset
        notifier.reset();

        // Verify reset to initial state
        expect(notifier.state, equals(const TrustedCircleSetupState()));
      });
    });

    group('loadContacts', () {
      test('loads contacts into state', () {
        final contacts = [
          TrustedContact.create(
            name: 'Loaded 1',
            phoneNumber: '+15551111111',
            relationship: 'Family',
          ),
          TrustedContact.create(
            name: 'Loaded 2',
            phoneNumber: '+15552222222',
            relationship: 'Friend',
          ),
        ];

        notifier.loadContacts(contacts);

        expect(notifier.state.contacts, equals(contacts));
      });

      test('replaces existing contacts', () {
        notifier.addContact(
          TrustedContact.create(
            name: 'Old Contact',
            phoneNumber: '+15550000000',
            relationship: 'Other',
          ),
        );

        final newContacts = [
          TrustedContact.create(
            name: 'New Contact',
            phoneNumber: '+15559999999',
            relationship: 'Family',
          ),
        ];

        notifier.loadContacts(newContacts);

        expect(notifier.state.contacts.length, equals(1));
        expect(notifier.state.contacts[0].name, equals('New Contact'));
      });

      test('clears error', () {
        notifier.setError('Some error');
        notifier.loadContacts([]);
        expect(notifier.state.error, isNull);
      });
    });
  });
}
