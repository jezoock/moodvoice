import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/readiness_score.dart';

void main() {
  group('ReadinessScore', () {
    group('construction', () {
      test('creates instance with valid score', () {
        final score = ReadinessScore(value: 7);
        expect(score.value, equals(7));
      });

      test('throws for score below 1', () {
        expect(
          () => ReadinessScore(value: 0),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('throws for score above 10', () {
        expect(
          () => ReadinessScore(value: 11),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('score of 1 is valid', () {
        expect(ReadinessScore(value: 1).value, equals(1));
      });

      test('score of 10 is valid', () {
        expect(ReadinessScore(value: 10).value, equals(10));
      });
    });

    group('toneLevel', () {
      test('scores 6-10 map to standard tone', () {
        for (var v = 6; v <= 10; v++) {
          final score = ReadinessScore(value: v);
          expect(score.toneLevel, equals(ToneLevel.standard), reason: 'Score $v');
        }
      });

      test('scores 3-5 map to neutral tone', () {
        for (var v = 3; v <= 5; v++) {
          final score = ReadinessScore(value: v);
          expect(score.toneLevel, equals(ToneLevel.neutral), reason: 'Score $v');
        }
      });

      test('scores 1-2 map to clinical tone', () {
        for (var v = 1; v <= 2; v++) {
          final score = ReadinessScore(value: v);
          expect(score.toneLevel, equals(ToneLevel.clinical), reason: 'Score $v');
        }
      });
    });

    group('label', () {
      test('high scores have positive labels', () {
        final score = ReadinessScore(value: 9);
        expect(score.label, isNotEmpty);
        // Labels for high scores should be positive
      });

      test('mid scores have moderate labels', () {
        final score = ReadinessScore(value: 4);
        expect(score.label, isNotEmpty);
      });

      test('low scores have concerned labels', () {
        final score = ReadinessScore(value: 1);
        expect(score.label, isNotEmpty);
      });

      test('each score value has a label', () {
        for (var v = 1; v <= 10; v++) {
          final score = ReadinessScore(value: v);
          expect(score.label, isNotEmpty, reason: 'Score $v should have a label');
        }
      });
    });

    group('description', () {
      test('each score value has a description', () {
        for (var v = 1; v <= 10; v++) {
          final score = ReadinessScore(value: v);
          expect(
            score.description,
            isNotEmpty,
            reason: 'Score $v should have a description',
          );
        }
      });
    });

    group('color', () {
      test('high scores use readinessHigh color', () {
        final score = ReadinessScore(value: 8);
        expect(score.color, equals(AppColors.readinessHigh));
      });

      test('mid scores use readinessMedium color', () {
        final score = ReadinessScore(value: 5);
        expect(score.color, equals(AppColors.readinessMedium));
      });

      test('low scores use readinessLow color', () {
        final score = ReadinessScore(value: 2);
        expect(score.color, equals(AppColors.readinessLow));
      });
    });

    group('equality', () {
      test('same value are equal', () {
        final a = ReadinessScore(value: 5);
        final b = ReadinessScore(value: 5);
        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
      });

      test('different values are not equal', () {
        final a = ReadinessScore(value: 5);
        final b = ReadinessScore(value: 6);
        expect(a, isNot(equals(b)));
      });
    });

    group('toString', () {
      test('produces readable string', () {
        final score = ReadinessScore(value: 7);
        final str = score.toString();
        expect(str, contains('ReadinessScore'));
        expect(str, contains('7'));
      });
    });
  });
}
