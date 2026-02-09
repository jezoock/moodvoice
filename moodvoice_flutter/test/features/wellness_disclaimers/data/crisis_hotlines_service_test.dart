import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/data/crisis_hotlines_service.dart';

void main() {
  group('CrisisHotlinesService', () {
    late CrisisHotlinesService service;

    setUp(() {
      service = CrisisHotlinesService();
    });

    group('getCrisisHotlines', () {
      test('returns non-empty list of hotlines', () {
        final hotlines = service.getCrisisHotlines();
        expect(hotlines, isNotEmpty);
      });

      test('includes National Suicide Prevention Lifeline (988)', () {
        final hotlines = service.getCrisisHotlines();
        final lifeline = hotlines.firstWhere(
          (h) => h.phoneNumber == '988',
          orElse: () => throw StateError('988 not found'),
        );

        expect(lifeline.name, contains('Suicide'));
        expect(lifeline.isTextLine, isFalse);
      });

      test('includes Crisis Text Line (741741)', () {
        final hotlines = service.getCrisisHotlines();
        final textLine = hotlines.firstWhere(
          (h) => h.phoneNumber == '741741',
          orElse: () => throw StateError('741741 not found'),
        );

        expect(textLine.name, contains('Text'));
        expect(textLine.isTextLine, isTrue);
      });

      test('all hotlines have required fields', () {
        final hotlines = service.getCrisisHotlines();

        for (final hotline in hotlines) {
          expect(hotline.name, isNotEmpty);
          expect(hotline.phoneNumber, isNotEmpty);
          expect(hotline.description, isNotEmpty);
          expect(hotline.country, isNotEmpty);
        }
      });

      test('all hotlines are US-based by default', () {
        final hotlines = service.getCrisisHotlines();

        for (final hotline in hotlines) {
          expect(hotline.country, equals('US'));
        }
      });
    });

    group('getCrisisHotlinesForCountry', () {
      test('returns US hotlines for US country code', () {
        final hotlines = service.getCrisisHotlinesForCountry('US');
        expect(hotlines, isNotEmpty);
        expect(hotlines.every((h) => h.country == 'US'), isTrue);
      });

      test('returns empty list for unsupported country', () {
        final hotlines = service.getCrisisHotlinesForCountry('XX');
        expect(hotlines, isEmpty);
      });
    });
  });
}
