import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/research_consent_record.dart';

void main() {
  group('ResearchConsentRecord', () {
    late DateTime testTimestamp;

    setUp(() {
      testTimestamp = DateTime.utc(2026, 2, 3, 10, 15, 30);
    });

    group('construction', () {
      test('creates with opted-in status', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record.isOptedIn, isTrue);
        expect(record.grantedAt, equals(testTimestamp));
        expect(record.version, equals(ResearchConsentRecord.currentVersion));
      });

      test('creates with opted-out status', () {
        final record = ResearchConsentRecord(
          isOptedIn: false,
          grantedAt: testTimestamp,
        );

        expect(record.isOptedIn, isFalse);
        expect(record.grantedAt, equals(testTimestamp));
      });

      test('creates with custom version', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 2,
        );

        expect(record.version, equals(2));
      });

      test('default version is currentVersion', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record.version, equals(ResearchConsentRecord.currentVersion));
      });
    });

    group('optIn factory', () {
      test('creates record with isOptedIn true', () {
        final record = ResearchConsentRecord.optIn();

        expect(record.isOptedIn, isTrue);
      });

      test('creates record with current UTC time', () {
        final before = DateTime.now().toUtc();
        final record = ResearchConsentRecord.optIn();
        final after = DateTime.now().toUtc();

        expect(
          record.grantedAt.isAfter(before) ||
              record.grantedAt.isAtSameMomentAs(before),
          isTrue,
        );
        expect(
          record.grantedAt.isBefore(after) ||
              record.grantedAt.isAtSameMomentAs(after),
          isTrue,
        );
        expect(record.grantedAt.isUtc, isTrue);
      });

      test('uses current version', () {
        final record = ResearchConsentRecord.optIn();
        expect(record.version, equals(ResearchConsentRecord.currentVersion));
      });
    });

    group('optOut factory', () {
      test('creates record with isOptedIn false', () {
        final record = ResearchConsentRecord.optOut();

        expect(record.isOptedIn, isFalse);
      });

      test('creates record with current UTC time', () {
        final before = DateTime.now().toUtc();
        final record = ResearchConsentRecord.optOut();
        final after = DateTime.now().toUtc();

        expect(
          record.grantedAt.isAfter(before) ||
              record.grantedAt.isAtSameMomentAs(before),
          isTrue,
        );
        expect(
          record.grantedAt.isBefore(after) ||
              record.grantedAt.isAtSameMomentAs(after),
          isTrue,
        );
        expect(record.grantedAt.isUtc, isTrue);
      });

      test('uses current version', () {
        final record = ResearchConsentRecord.optOut();
        expect(record.version, equals(ResearchConsentRecord.currentVersion));
      });
    });

    group('isValid', () {
      test('returns true for opted-in consent', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record.isValid, isTrue);
      });

      test('returns true for opted-out consent', () {
        final record = ResearchConsentRecord(
          isOptedIn: false,
          grantedAt: testTimestamp,
        );

        expect(record.isValid, isTrue);
      });
    });

    group('formattedGrantedAt', () {
      test('formats timestamp for display', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 0),
        );

        final formatted = record.formattedGrantedAt;
        // Should contain date components
        expect(formatted, contains('2026'));
        expect(formatted, contains('3'));
      });
    });

    group('copyWith', () {
      test('copies with new isOptedIn', () {
        final original = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        final copied = original.copyWith(isOptedIn: false);

        expect(copied.isOptedIn, isFalse);
        expect(copied.grantedAt, equals(testTimestamp));
        expect(copied.version, equals(original.version));
      });

      test('copies with new grantedAt', () {
        final original = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );
        final newTime = DateTime.utc(2026, 3, 15);

        final copied = original.copyWith(grantedAt: newTime);

        expect(copied.isOptedIn, isTrue);
        expect(copied.grantedAt, equals(newTime));
      });

      test('copies with new version', () {
        final original = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 1,
        );

        final copied = original.copyWith(version: 2);

        expect(copied.version, equals(2));
      });

      test('preserves unchanged fields', () {
        final original = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 1,
        );

        final copied = original.copyWith();

        expect(copied.isOptedIn, equals(original.isOptedIn));
        expect(copied.grantedAt, equals(original.grantedAt));
        expect(copied.version, equals(original.version));
      });
    });

    group('equality', () {
      test('equal records are equal', () {
        final record1 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );
        final record2 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record1, equals(record2));
      });

      test('different isOptedIn makes records unequal', () {
        final record1 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );
        final record2 = ResearchConsentRecord(
          isOptedIn: false,
          grantedAt: testTimestamp,
        );

        expect(record1, isNot(equals(record2)));
      });

      test('different timestamp makes records unequal', () {
        final record1 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );
        final record2 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp.add(const Duration(seconds: 1)),
        );

        expect(record1, isNot(equals(record2)));
      });

      test('different version makes records unequal', () {
        final record1 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 1,
        );
        final record2 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 2,
        );

        expect(record1, isNot(equals(record2)));
      });
    });

    group('hashCode', () {
      test('equal records have same hashCode', () {
        final record1 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );
        final record2 = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record1.hashCode, equals(record2.hashCode));
      });
    });

    group('toString', () {
      test('includes isOptedIn', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record.toString(), contains('isOptedIn: true'));
      });

      test('includes grantedAt', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
        );

        expect(record.toString(), contains('grantedAt'));
      });
    });

    group('toJson and fromJson', () {
      test('serializes to JSON map', () {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 1,
        );

        final json = record.toJson();

        expect(json['isOptedIn'], isTrue);
        expect(json['grantedAt'], equals(testTimestamp.toIso8601String()));
        expect(json['version'], equals(1));
      });

      test('deserializes from JSON map', () {
        final json = {
          'isOptedIn': false,
          'grantedAt': testTimestamp.toIso8601String(),
          'version': 1,
        };

        final record = ResearchConsentRecord.fromJson(json);

        expect(record.isOptedIn, isFalse);
        expect(record.grantedAt, equals(testTimestamp));
        expect(record.version, equals(1));
      });

      test('round-trip preserves all fields for opted-in', () {
        final original = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: testTimestamp,
          version: 2,
        );

        final json = original.toJson();
        final restored = ResearchConsentRecord.fromJson(json);

        expect(restored, equals(original));
      });

      test('round-trip preserves all fields for opted-out', () {
        final original = ResearchConsentRecord(
          isOptedIn: false,
          grantedAt: testTimestamp,
          version: 1,
        );

        final json = original.toJson();
        final restored = ResearchConsentRecord.fromJson(json);

        expect(restored, equals(original));
      });
    });
  });
}
