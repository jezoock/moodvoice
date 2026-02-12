import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/notification_tier.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';

void main() {
  group('TrustedContact', () {
    group('constructor', () {
      test('creates contact with all required fields', () {
        final contact = TrustedContact(
          id: 'test-123',
          name: 'John Doe',
          phoneNumber: '+15551234567',
          relationship: 'Family',
          notificationTier: NotificationTier.tier2ImOkayFirst,
          createdAt: DateTime.utc(2026, 2, 4, 12),
        );

        expect(contact.id, equals('test-123'));
        expect(contact.name, equals('John Doe'));
        expect(contact.phoneNumber, equals('+15551234567'));
        expect(contact.relationship, equals('Family'));
        expect(
          contact.notificationTier,
          equals(NotificationTier.tier2ImOkayFirst),
        );
        expect(contact.createdAt, equals(DateTime.utc(2026, 2, 4, 12)));
      });
    });

    group('create factory', () {
      test('creates contact with generated ID', () {
        final contact = TrustedContact.create(
          name: 'Jane Smith',
          phoneNumber: '+15559876543',
          relationship: 'Friend',
        );

        expect(contact.id, isNotEmpty);
        expect(contact.name, equals('Jane Smith'));
        expect(contact.phoneNumber, equals('+15559876543'));
        expect(contact.relationship, equals('Friend'));
      });

      test('uses default tier2 notification tier', () {
        final contact = TrustedContact.create(
          name: 'Test User',
          phoneNumber: '+15551111111',
          relationship: 'Partner',
        );

        expect(
          contact.notificationTier,
          equals(NotificationTier.tier2ImOkayFirst),
        );
      });

      test('accepts custom notification tier', () {
        final contact = TrustedContact.create(
          name: 'Test User',
          phoneNumber: '+15551111111',
          relationship: 'Other',
          notificationTier: NotificationTier.tier3AutoNotify,
        );

        expect(
          contact.notificationTier,
          equals(NotificationTier.tier3AutoNotify),
        );
      });

      test('sets createdAt in UTC', () {
        final before = DateTime.now().toUtc();
        final contact = TrustedContact.create(
          name: 'Test',
          phoneNumber: '+1555000000',
          relationship: 'Family',
        );
        final after = DateTime.now().toUtc();

        expect(contact.createdAt.isUtc, isTrue);
        expect(
          contact.createdAt.isAfter(before) ||
              contact.createdAt.isAtSameMomentAs(before),
          isTrue,
        );
        expect(
          contact.createdAt.isBefore(after) ||
              contact.createdAt.isAtSameMomentAs(after),
          isTrue,
        );
      });
    });

    group('copyWith', () {
      late TrustedContact original;

      setUp(() {
        original = TrustedContact(
          id: 'original-id',
          name: 'Original Name',
          phoneNumber: '+15550000000',
          relationship: 'Family',
          notificationTier: NotificationTier.tier1FrequentCheckIn,
          createdAt: DateTime.utc(2026),
        );
      });

      test('copies all fields when none specified', () {
        final copy = original.copyWith();
        expect(copy, equals(original));
      });

      test('updates name only', () {
        final copy = original.copyWith(name: 'New Name');
        expect(copy.name, equals('New Name'));
        expect(copy.id, equals(original.id));
        expect(copy.phoneNumber, equals(original.phoneNumber));
      });

      test('updates phoneNumber only', () {
        final copy = original.copyWith(phoneNumber: '+15559999999');
        expect(copy.phoneNumber, equals('+15559999999'));
        expect(copy.name, equals(original.name));
      });

      test('updates relationship only', () {
        final copy = original.copyWith(relationship: 'Friend');
        expect(copy.relationship, equals('Friend'));
      });

      test('updates notificationTier only', () {
        final copy = original.copyWith(
          notificationTier: NotificationTier.tier3AutoNotify,
        );
        expect(copy.notificationTier, equals(NotificationTier.tier3AutoNotify));
      });
    });

    group('JSON serialization', () {
      late TrustedContact contact;
      late Map<String, dynamic> json;

      setUp(() {
        contact = TrustedContact(
          id: 'json-test-id',
          name: 'JSON Test',
          phoneNumber: '+15555555555',
          relationship: 'Partner',
          notificationTier: NotificationTier.tier2ImOkayFirst,
          createdAt: DateTime.utc(2026, 2, 4, 15, 30, 45),
        );
        json = contact.toJson();
      });

      test('toJson includes all fields', () {
        expect(json['id'], equals('json-test-id'));
        expect(json['name'], equals('JSON Test'));
        expect(json['phoneNumber'], equals('+15555555555'));
        expect(json['relationship'], equals('Partner'));
        expect(json['notificationTier'], equals('tier2ImOkayFirst'));
        expect(json['createdAt'], equals('2026-02-04T15:30:45.000Z'));
      });

      test('fromJson restores all fields', () {
        final restored = TrustedContact.fromJson(json);

        expect(restored.id, equals(contact.id));
        expect(restored.name, equals(contact.name));
        expect(restored.phoneNumber, equals(contact.phoneNumber));
        expect(restored.relationship, equals(contact.relationship));
        expect(restored.notificationTier, equals(contact.notificationTier));
        expect(restored.createdAt, equals(contact.createdAt));
      });

      test('roundtrip serialization preserves equality', () {
        final restored = TrustedContact.fromJson(contact.toJson());
        expect(restored, equals(contact));
      });
    });

    group('equality', () {
      test('equal contacts are equal', () {
        final contact1 = TrustedContact(
          id: 'same-id',
          name: 'Same Name',
          phoneNumber: '+15551234567',
          relationship: 'Family',
          notificationTier: NotificationTier.tier2ImOkayFirst,
          createdAt: DateTime.utc(2026),
        );

        final contact2 = TrustedContact(
          id: 'same-id',
          name: 'Same Name',
          phoneNumber: '+15551234567',
          relationship: 'Family',
          notificationTier: NotificationTier.tier2ImOkayFirst,
          createdAt: DateTime.utc(2026),
        );

        expect(contact1, equals(contact2));
        expect(contact1.hashCode, equals(contact2.hashCode));
      });

      test('different IDs are not equal', () {
        final contact1 = TrustedContact.create(
          name: 'Test',
          phoneNumber: '+15551234567',
          relationship: 'Family',
        );
        final contact2 = TrustedContact.create(
          name: 'Test',
          phoneNumber: '+15551234567',
          relationship: 'Family',
        );

        expect(contact1, isNot(equals(contact2)));
      });
    });

    group('toString', () {
      test('includes all field information', () {
        final contact = TrustedContact(
          id: 'toString-test',
          name: 'ToString Test',
          phoneNumber: '+15550001111',
          relationship: 'Friend',
          notificationTier: NotificationTier.tier3AutoNotify,
          createdAt: DateTime.utc(2026, 2, 4),
        );

        final string = contact.toString();

        expect(string, contains('toString-test'));
        expect(string, contains('ToString Test'));
        expect(string, contains('+15550001111'));
        expect(string, contains('Friend'));
        expect(string, contains('tier3AutoNotify'));
      });
    });
  });

  group('ContactRelationship', () {
    test('has expected values', () {
      expect(ContactRelationship.family, equals('Family'));
      expect(ContactRelationship.friend, equals('Friend'));
      expect(ContactRelationship.partner, equals('Partner'));
      expect(ContactRelationship.other, equals('Other'));
    });

    test('all list contains all values', () {
      expect(ContactRelationship.all, hasLength(4));
      expect(
        ContactRelationship.all,
        containsAll([
          ContactRelationship.family,
          ContactRelationship.friend,
          ContactRelationship.partner,
          ContactRelationship.other,
        ]),
      );
    });
  });

  group('TrustedContactValidation', () {
    group('maxContacts', () {
      test('is 3', () {
        expect(TrustedContactValidation.maxContacts, equals(3));
      });
    });

    group('validateName', () {
      test('returns error for null', () {
        expect(TrustedContactValidation.validateName(null), isNotNull);
      });

      test('returns error for empty string', () {
        expect(TrustedContactValidation.validateName(''), isNotNull);
      });

      test('returns error for whitespace only', () {
        expect(TrustedContactValidation.validateName('   '), isNotNull);
      });

      test('returns error for too short name', () {
        expect(TrustedContactValidation.validateName('A'), isNotNull);
      });

      test('returns error for too long name', () {
        final longName = 'A' * 51;
        expect(TrustedContactValidation.validateName(longName), isNotNull);
      });

      test('returns null for valid name', () {
        expect(TrustedContactValidation.validateName('John Doe'), isNull);
      });

      test('returns null for minimum length name', () {
        expect(TrustedContactValidation.validateName('Jo'), isNull);
      });

      test('returns null for maximum length name', () {
        final maxName = 'A' * 50;
        expect(TrustedContactValidation.validateName(maxName), isNull);
      });
    });

    group('validatePhoneNumber', () {
      test('returns error for null', () {
        expect(TrustedContactValidation.validatePhoneNumber(null), isNotNull);
      });

      test('returns error for empty string', () {
        expect(TrustedContactValidation.validatePhoneNumber(''), isNotNull);
      });

      test('returns error for too short number', () {
        expect(
          TrustedContactValidation.validatePhoneNumber('123456'),
          isNotNull,
        );
      });

      test('returns error for letters', () {
        expect(
          TrustedContactValidation.validatePhoneNumber('555-CALL'),
          isNotNull,
        );
      });

      test('returns null for valid E.164 format', () {
        expect(
          TrustedContactValidation.validatePhoneNumber('+15551234567'),
          isNull,
        );
      });

      test('returns null for valid local format with dashes', () {
        expect(
          TrustedContactValidation.validatePhoneNumber('555-123-4567'),
          isNull,
        );
      });

      test('returns null for valid format with parentheses', () {
        expect(
          TrustedContactValidation.validatePhoneNumber('(555) 123-4567'),
          isNull,
        );
      });

      test('returns null for valid format with dots', () {
        expect(
          TrustedContactValidation.validatePhoneNumber('555.123.4567'),
          isNull,
        );
      });
    });

    group('validateRelationship', () {
      test('returns error for null', () {
        expect(TrustedContactValidation.validateRelationship(null), isNotNull);
      });

      test('returns error for empty string', () {
        expect(TrustedContactValidation.validateRelationship(''), isNotNull);
      });

      test('returns null for valid relationship', () {
        expect(TrustedContactValidation.validateRelationship('Family'), isNull);
      });
    });

    group('isDuplicatePhoneNumber', () {
      late List<TrustedContact> existingContacts;

      setUp(() {
        existingContacts = [
          TrustedContact.create(
            name: 'Contact 1',
            phoneNumber: '+15551111111',
            relationship: 'Family',
          ),
          TrustedContact.create(
            name: 'Contact 2',
            phoneNumber: '555-222-2222',
            relationship: 'Friend',
          ),
        ];
      });

      test('returns true for exact duplicate', () {
        expect(
          TrustedContactValidation.isDuplicatePhoneNumber(
            '+15551111111',
            existingContacts,
          ),
          isTrue,
        );
      });

      test('returns true for duplicate with different formatting', () {
        // +1-555-111-1111 should match +15551111111 after normalization
        expect(
          TrustedContactValidation.isDuplicatePhoneNumber(
            '+1-555-111-1111',
            existingContacts,
          ),
          isTrue,
        );
      });

      test('returns false for new number', () {
        expect(
          TrustedContactValidation.isDuplicatePhoneNumber(
            '+15553333333',
            existingContacts,
          ),
          isFalse,
        );
      });

      test('returns false when excluding current contact ID', () {
        expect(
          TrustedContactValidation.isDuplicatePhoneNumber(
            '+15551111111',
            existingContacts,
            excludeId: existingContacts[0].id,
          ),
          isFalse,
        );
      });

      test('returns true for other duplicate when excluding different ID', () {
        expect(
          TrustedContactValidation.isDuplicatePhoneNumber(
            '+15551111111',
            existingContacts,
            excludeId: existingContacts[1].id,
          ),
          isTrue,
        );
      });
    });
  });
}
