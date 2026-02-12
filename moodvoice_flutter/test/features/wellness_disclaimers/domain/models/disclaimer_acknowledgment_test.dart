import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/disclaimer_acknowledgment.dart';

void main() {
  group('DisclaimerAcknowledgment', () {
    final testTime = DateTime.utc(2026, 2, 5, 10, 30);

    group('construction', () {
      test('creates instance with required fields', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        expect(acknowledgment.acknowledgedAt, equals(testTime));
        expect(acknowledgment.version, equals('1.0'));
      });

      test('default version is currentVersion', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        expect(
          acknowledgment.version,
          equals(DisclaimerAcknowledgment.currentVersion),
        );
      });
    });

    group('DisclaimerAcknowledgment.now factory', () {
      test('creates instance with current UTC time', () {
        final before = DateTime.now().toUtc();
        final acknowledgment = DisclaimerAcknowledgment.now();
        final after = DateTime.now().toUtc();

        expect(
          acknowledgment.acknowledgedAt
              .isAfter(before.subtract(const Duration(seconds: 1))),
          isTrue,
        );
        expect(
          acknowledgment.acknowledgedAt
              .isBefore(after.add(const Duration(seconds: 1))),
          isTrue,
        );
      });

      test('uses current version', () {
        final acknowledgment = DisclaimerAcknowledgment.now();
        expect(
          acknowledgment.version,
          equals(DisclaimerAcknowledgment.currentVersion),
        );
      });
    });

    group('formattedAcknowledgedAt', () {
      test('formats timestamp for display', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: DateTime.utc(2026, 2, 5, 15, 30),
        );

        // The format includes "at" between date and time
        final formatted = acknowledgment.formattedAcknowledgedAt;
        expect(formatted, contains('February'));
        expect(formatted, contains('2026'));
        expect(formatted, contains('at'));
      });
    });

    group('isCurrentVersion', () {
      test('returns true when version matches current', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        expect(acknowledgment.isCurrentVersion, isTrue);
      });

      test('returns false when version does not match current', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
          version: '0.9',
        );

        expect(acknowledgment.isCurrentVersion, isFalse);
      });
    });

    group('copyWith', () {
      test('copies with new acknowledgedAt', () {
        final original = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );
        final newTime = DateTime.utc(2026, 3, 10);
        final copied = original.copyWith(acknowledgedAt: newTime);

        expect(copied.acknowledgedAt, equals(newTime));
        expect(copied.version, equals('1.0'));
      });

      test('copies with new version', () {
        final original = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );
        final copied = original.copyWith(version: '2.0');

        expect(copied.acknowledgedAt, equals(testTime));
        expect(copied.version, equals('2.0'));
      });

      test('returns identical when no changes', () {
        final original = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );
        final copied = original.copyWith();

        expect(copied, equals(original));
      });
    });

    group('JSON serialization', () {
      test('toJson creates valid map', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        final json = acknowledgment.toJson();

        expect(json['acknowledgedAt'], equals(testTime.toIso8601String()));
        expect(json['version'], equals('1.0'));
      });

      test('fromJson creates valid instance', () {
        final json = {
          'acknowledgedAt': testTime.toIso8601String(),
          'version': '1.0',
        };

        final acknowledgment = DisclaimerAcknowledgment.fromJson(json);

        expect(acknowledgment.acknowledgedAt, equals(testTime));
        expect(acknowledgment.version, equals('1.0'));
      });

      test('round-trips through JSON', () {
        final original = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        final json = original.toJson();
        final restored = DisclaimerAcknowledgment.fromJson(json);

        expect(restored, equals(original));
      });
    });

    group('equality', () {
      test('equal when all fields match', () {
        final a = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );
        final b = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
      });

      test('not equal when acknowledgedAt differs', () {
        final a = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );
        final b = DisclaimerAcknowledgment(
          acknowledgedAt: testTime.add(const Duration(hours: 1)),
        );

        expect(a, isNot(equals(b)));
      });

      test('not equal when version differs', () {
        final a = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );
        final b = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
          version: '2.0',
        );

        expect(a, isNot(equals(b)));
      });
    });

    group('toString', () {
      test('returns descriptive string', () {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: testTime,
        );

        final str = acknowledgment.toString();

        expect(str, contains('DisclaimerAcknowledgment'));
        expect(str, contains('1.0'));
      });
    });
  });
}
