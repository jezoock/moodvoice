import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/notification_tier.dart';

void main() {
  group('NotificationTier', () {
    group('values', () {
      test('has exactly 3 tiers', () {
        expect(NotificationTier.values.length, equals(3));
      });

      test('contains expected values', () {
        expect(
          NotificationTier.values,
          containsAll([
            NotificationTier.tier1FrequentCheckIn,
            NotificationTier.tier2ImOkayFirst,
            NotificationTier.tier3AutoNotify,
          ]),
        );
      });
    });

    group('label extension', () {
      test('tier1 has correct label', () {
        expect(
          NotificationTier.tier1FrequentCheckIn.label,
          equals('Check In More Often'),
        );
      });

      test('tier2 has correct label', () {
        expect(
          NotificationTier.tier2ImOkayFirst.label,
          equals('Ask Me First'),
        );
      });

      test('tier3 has correct label', () {
        expect(
          NotificationTier.tier3AutoNotify.label,
          equals('Auto-Notify'),
        );
      });
    });

    group('description extension', () {
      test('tier1 description mentions no notification', () {
        expect(
          NotificationTier.tier1FrequentCheckIn.description,
          contains('never notified'),
        );
      });

      test('tier2 description mentions asking first', () {
        expect(
          NotificationTier.tier2ImOkayFirst.description,
          contains('always ask'),
        );
      });

      test('tier3 description mentions automatic notification', () {
        expect(
          NotificationTier.tier3AutoNotify.description,
          contains('may be notified'),
        );
      });
    });

    group('shortDescription extension', () {
      test('tier1 has short description', () {
        expect(
          NotificationTier.tier1FrequentCheckIn.shortDescription,
          isNotEmpty,
        );
      });

      test('tier2 has short description', () {
        expect(
          NotificationTier.tier2ImOkayFirst.shortDescription,
          isNotEmpty,
        );
      });

      test('tier3 has short description', () {
        expect(
          NotificationTier.tier3AutoNotify.shortDescription,
          isNotEmpty,
        );
      });
    });

    group('JSON serialization', () {
      test('toJson returns tier name', () {
        expect(
          NotificationTier.tier1FrequentCheckIn.toJson(),
          equals('tier1FrequentCheckIn'),
        );
        expect(
          NotificationTier.tier2ImOkayFirst.toJson(),
          equals('tier2ImOkayFirst'),
        );
        expect(
          NotificationTier.tier3AutoNotify.toJson(),
          equals('tier3AutoNotify'),
        );
      });

      test('fromJson restores tier1', () {
        expect(
          NotificationTierExtension.fromJson('tier1FrequentCheckIn'),
          equals(NotificationTier.tier1FrequentCheckIn),
        );
      });

      test('fromJson restores tier2', () {
        expect(
          NotificationTierExtension.fromJson('tier2ImOkayFirst'),
          equals(NotificationTier.tier2ImOkayFirst),
        );
      });

      test('fromJson restores tier3', () {
        expect(
          NotificationTierExtension.fromJson('tier3AutoNotify'),
          equals(NotificationTier.tier3AutoNotify),
        );
      });

      test('fromJson returns safe default for invalid input', () {
        expect(
          NotificationTierExtension.fromJson('invalid'),
          equals(NotificationTier.tier2ImOkayFirst),
        );
      });

      test('fromJson returns safe default for empty string', () {
        expect(
          NotificationTierExtension.fromJson(''),
          equals(NotificationTier.tier2ImOkayFirst),
        );
      });

      test('roundtrip serialization works for all tiers', () {
        for (final tier in NotificationTier.values) {
          final json = tier.toJson();
          final restored = NotificationTierExtension.fromJson(json);
          expect(restored, equals(tier));
        }
      });
    });
  });
}
