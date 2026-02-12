import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

void main() {
  group('ConsentRecord', () {
    late DateTime testTimestamp;

    setUp(() {
      testTimestamp = DateTime.utc(2026, 2, 3, 10, 15, 30);
    });

    group('construction', () {
      test('creates with edge preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.preference, equals(ProcessingPreference.edge));
        expect(record.grantedAt, equals(testTimestamp));
        expect(record.version, equals(ConsentRecord.currentVersion));
      });

      test('creates with cloud preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: testTimestamp,
        );

        expect(record.preference, equals(ProcessingPreference.cloud));
        expect(record.grantedAt, equals(testTimestamp));
      });

      test('creates with custom version', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
          version: 2,
        );

        expect(record.version, equals(2));
      });

      test('default version is currentVersion', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.version, equals(ConsentRecord.currentVersion));
      });
    });

    group('now factory', () {
      test('creates record with current UTC time', () {
        final before = DateTime.now().toUtc();
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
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
        final record =
            ConsentRecord.now(preference: ProcessingPreference.cloud);
        expect(record.version, equals(ConsentRecord.currentVersion));
      });
    });

    group('isValid', () {
      test('returns true for valid consent', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.isValid, isTrue);
      });

      test('returns true for both preferences', () {
        final edgeRecord = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final cloudRecord = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: testTimestamp,
        );

        expect(edgeRecord.isValid, isTrue);
        expect(cloudRecord.isValid, isTrue);
      });
    });

    group('isEdgeProcessing', () {
      test('returns true for edge preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.isEdgeProcessing, isTrue);
      });

      test('returns false for cloud preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: testTimestamp,
        );

        expect(record.isEdgeProcessing, isFalse);
      });
    });

    group('isCloudProcessing', () {
      test('returns true for cloud preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: testTimestamp,
        );

        expect(record.isCloudProcessing, isTrue);
      });

      test('returns false for edge preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.isCloudProcessing, isFalse);
      });
    });

    group('formattedGrantedAt', () {
      test('formats timestamp for display', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15),
        );

        final formatted = record.formattedGrantedAt;
        // Should contain date components
        expect(formatted, contains('2026'));
        expect(formatted, contains('3'));
      });
    });

    group('copyWith', () {
      test('copies with new preference', () {
        final original = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        final copied =
            original.copyWith(preference: ProcessingPreference.cloud);

        expect(copied.preference, equals(ProcessingPreference.cloud));
        expect(copied.grantedAt, equals(testTimestamp));
        expect(copied.version, equals(original.version));
      });

      test('copies with new grantedAt', () {
        final original = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final newTime = DateTime.utc(2026, 3, 15);

        final copied = original.copyWith(grantedAt: newTime);

        expect(copied.preference, equals(ProcessingPreference.edge));
        expect(copied.grantedAt, equals(newTime));
      });

      test('copies with new version', () {
        final original = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        final copied = original.copyWith(version: 2);

        expect(copied.version, equals(2));
      });
    });

    group('equality', () {
      test('equal records are equal', () {
        final record1 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final record2 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record1, equals(record2));
      });

      test('different preference makes records unequal', () {
        final record1 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final record2 = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: testTimestamp,
        );

        expect(record1, isNot(equals(record2)));
      });

      test('different timestamp makes records unequal', () {
        final record1 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final record2 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp.add(const Duration(seconds: 1)),
        );

        expect(record1, isNot(equals(record2)));
      });

      test('different version makes records unequal', () {
        final record1 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final record2 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
          version: 2,
        );

        expect(record1, isNot(equals(record2)));
      });
    });

    group('hashCode', () {
      test('equal records have same hashCode', () {
        final record1 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );
        final record2 = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record1.hashCode, equals(record2.hashCode));
      });
    });

    group('toString', () {
      test('includes preference', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.toString(), contains('edge'));
      });

      test('includes grantedAt', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        expect(record.toString(), contains('grantedAt'));
      });
    });

    group('toJson and fromJson', () {
      test('serializes to JSON map', () {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: testTimestamp,
        );

        final json = record.toJson();

        expect(json['preference'], equals('edge'));
        expect(json['grantedAt'], equals(testTimestamp.toIso8601String()));
        expect(json['version'], equals(1));
      });

      test('deserializes from JSON map', () {
        final json = {
          'preference': 'cloud',
          'grantedAt': testTimestamp.toIso8601String(),
          'version': 1,
        };

        final record = ConsentRecord.fromJson(json);

        expect(record.preference, equals(ProcessingPreference.cloud));
        expect(record.grantedAt, equals(testTimestamp));
        expect(record.version, equals(1));
      });

      test('round-trip preserves all fields', () {
        final original = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: testTimestamp,
          version: 2,
        );

        final json = original.toJson();
        final restored = ConsentRecord.fromJson(json);

        expect(restored, equals(original));
      });
    });
  });
}
