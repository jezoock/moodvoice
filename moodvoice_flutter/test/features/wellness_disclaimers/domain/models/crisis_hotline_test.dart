import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/crisis_hotline.dart';

void main() {
  group('CrisisHotline', () {
    group('construction', () {
      test('creates instance with required fields', () {
        const hotline = CrisisHotline(
          name: 'National Suicide Prevention Lifeline',
          phoneNumber: '988',
          description: '24/7 crisis support',
        );

        expect(hotline.name, equals('National Suicide Prevention Lifeline'));
        expect(hotline.phoneNumber, equals('988'));
        expect(hotline.description, equals('24/7 crisis support'));
        expect(hotline.country, equals('US'));
        expect(hotline.isTextLine, isFalse);
      });

      test('creates instance with all optional fields', () {
        const hotline = CrisisHotline(
          name: 'Crisis Text Line',
          phoneNumber: '741741',
          description: 'Text HOME to talk',
          isTextLine: true,
        );

        expect(hotline.name, equals('Crisis Text Line'));
        expect(hotline.phoneNumber, equals('741741'));
        expect(hotline.description, equals('Text HOME to talk'));
        expect(hotline.country, equals('US'));
        expect(hotline.isTextLine, isTrue);
      });
    });

    group('phoneUri', () {
      test('returns tel: URI for phone lines', () {
        const hotline = CrisisHotline(
          name: 'Lifeline',
          phoneNumber: '988',
          description: 'Support',
        );

        expect(hotline.phoneUri, equals(Uri.parse('tel:988')));
      });

      test('returns sms: URI for text lines', () {
        const hotline = CrisisHotline(
          name: 'Text Line',
          phoneNumber: '741741',
          description: 'Text support',
          isTextLine: true,
        );

        expect(hotline.phoneUri, equals(Uri.parse('sms:741741')));
      });
    });

    group('copyWith', () {
      test('copies with new name', () {
        const original = CrisisHotline(
          name: 'Original',
          phoneNumber: '123',
          description: 'Desc',
        );
        final copied = original.copyWith(name: 'New Name');

        expect(copied.name, equals('New Name'));
        expect(copied.phoneNumber, equals('123'));
        expect(copied.description, equals('Desc'));
      });

      test('copies with new phoneNumber', () {
        const original = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );
        final copied = original.copyWith(phoneNumber: '456');

        expect(copied.name, equals('Name'));
        expect(copied.phoneNumber, equals('456'));
      });

      test('copies with new description', () {
        const original = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Original',
        );
        final copied = original.copyWith(description: 'New Desc');

        expect(copied.description, equals('New Desc'));
      });

      test('copies with new country', () {
        const original = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );
        final copied = original.copyWith(country: 'UK');

        expect(copied.country, equals('UK'));
      });

      test('copies with new isTextLine', () {
        const original = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );
        final copied = original.copyWith(isTextLine: true);

        expect(copied.isTextLine, isTrue);
      });
    });

    group('equality', () {
      test('equal when all fields match', () {
        const a = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );
        const b = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );

        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
      });

      test('not equal when name differs', () {
        const a = CrisisHotline(
          name: 'Name A',
          phoneNumber: '123',
          description: 'Desc',
        );
        const b = CrisisHotline(
          name: 'Name B',
          phoneNumber: '123',
          description: 'Desc',
        );

        expect(a, isNot(equals(b)));
      });

      test('not equal when phoneNumber differs', () {
        const a = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );
        const b = CrisisHotline(
          name: 'Name',
          phoneNumber: '456',
          description: 'Desc',
        );

        expect(a, isNot(equals(b)));
      });

      test('not equal when isTextLine differs', () {
        const a = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
        );
        const b = CrisisHotline(
          name: 'Name',
          phoneNumber: '123',
          description: 'Desc',
          isTextLine: true,
        );

        expect(a, isNot(equals(b)));
      });
    });

    group('toString', () {
      test('returns descriptive string', () {
        const hotline = CrisisHotline(
          name: 'Lifeline',
          phoneNumber: '988',
          description: 'Support',
        );

        final str = hotline.toString();

        expect(str, contains('CrisisHotline'));
        expect(str, contains('Lifeline'));
        expect(str, contains('988'));
      });
    });
  });
}
