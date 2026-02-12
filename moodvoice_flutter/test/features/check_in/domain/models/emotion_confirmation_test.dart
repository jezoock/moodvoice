import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/emotion_confirmation.dart';

void main() {
  group('EmotionConfirmation', () {
    test('creates with required fields', () {
      const confirmation = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
      );
      expect(confirmation.emotion, 'calm');
      expect(confirmation.wasCorrected, isFalse);
      expect(confirmation.notes, isNull);
    });

    test('creates with optional notes', () {
      const confirmation = EmotionConfirmation(
        emotion: 'anxious',
        wasCorrected: true,
        notes: 'Work stress',
      );
      expect(confirmation.emotion, 'anxious');
      expect(confirmation.wasCorrected, isTrue);
      expect(confirmation.notes, 'Work stress');
    });

    test('equality compares all fields', () {
      const a = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
        notes: 'note',
      );
      const b = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
        notes: 'note',
      );
      expect(a, equals(b));
    });

    test('inequality when emotion differs', () {
      const a = EmotionConfirmation(emotion: 'calm', wasCorrected: false);
      const b = EmotionConfirmation(emotion: 'sad', wasCorrected: false);
      expect(a, isNot(equals(b)));
    });

    test('inequality when wasCorrected differs', () {
      const a = EmotionConfirmation(emotion: 'calm', wasCorrected: false);
      const b = EmotionConfirmation(emotion: 'calm', wasCorrected: true);
      expect(a, isNot(equals(b)));
    });

    test('inequality when notes differ', () {
      const a = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
        notes: 'a',
      );
      const b = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
        notes: 'b',
      );
      expect(a, isNot(equals(b)));
    });

    test('hashCode matches for equal objects', () {
      const a = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
        notes: 'note',
      );
      const b = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
        notes: 'note',
      );
      expect(a.hashCode, equals(b.hashCode));
    });

    test('toString provides useful representation', () {
      const confirmation = EmotionConfirmation(
        emotion: 'calm',
        wasCorrected: false,
      );
      expect(confirmation.toString(), contains('calm'));
      expect(confirmation.toString(), contains('wasCorrected'));
    });
  });
}
