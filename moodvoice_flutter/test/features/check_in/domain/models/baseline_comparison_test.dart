import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';

void main() {
  group('BaselineDirection', () {
    test('has all expected values', () {
      expect(BaselineDirection.values, hasLength(4));
      expect(BaselineDirection.values, contains(BaselineDirection.above));
      expect(BaselineDirection.values, contains(BaselineDirection.at));
      expect(BaselineDirection.values, contains(BaselineDirection.below));
      expect(BaselineDirection.values, contains(BaselineDirection.unknown));
    });
  });

  group('BaselineComparison.fromScore', () {
    test('returns unknown direction when baseline is null', () {
      final comparison = BaselineComparison.fromScore(7, null);
      expect(comparison.baseline, isNull);
      expect(comparison.delta, 0);
      expect(comparison.direction, BaselineDirection.unknown);
    });

    test('returns above when delta > 0.5', () {
      final comparison = BaselineComparison.fromScore(8, 6.0);
      expect(comparison.baseline, 6.0);
      expect(comparison.delta, 2.0);
      expect(comparison.direction, BaselineDirection.above);
    });

    test('returns below when delta < -0.5', () {
      final comparison = BaselineComparison.fromScore(4, 6.0);
      expect(comparison.baseline, 6.0);
      expect(comparison.delta, -2.0);
      expect(comparison.direction, BaselineDirection.below);
    });

    test('returns at when delta is within threshold', () {
      final comparison = BaselineComparison.fromScore(6, 6.2);
      expect(comparison.baseline, 6.2);
      expect(comparison.delta, closeTo(-0.2, 0.01));
      expect(comparison.direction, BaselineDirection.at);
    });

    test('returns at when delta is exactly 0.5', () {
      final comparison = BaselineComparison.fromScore(7, 6.5);
      expect(comparison.direction, BaselineDirection.at);
    });

    test('returns at when delta is exactly -0.5', () {
      final comparison = BaselineComparison.fromScore(6, 6.5);
      expect(comparison.direction, BaselineDirection.at);
    });

    test('returns above when delta is just over 0.5', () {
      final comparison = BaselineComparison.fromScore(7, 6.4);
      expect(comparison.delta, closeTo(0.6, 0.01));
      expect(comparison.direction, BaselineDirection.above);
    });

    test('returns below when delta is just under -0.5', () {
      final comparison = BaselineComparison.fromScore(6, 6.6);
      expect(comparison.delta, closeTo(-0.6, 0.01));
      expect(comparison.direction, BaselineDirection.below);
    });
  });

  group('BaselineComparison.displayText', () {
    test('shows higher message for above direction', () {
      final comparison = BaselineComparison.fromScore(8, 6.2);
      expect(comparison.displayText, 'Higher than your usual 6');
    });

    test('shows lower message for below direction', () {
      final comparison = BaselineComparison.fromScore(4, 6.2);
      expect(comparison.displayText, 'Lower than your usual 6');
    });

    test('shows right around message for at direction', () {
      final comparison = BaselineComparison.fromScore(6, 6.2);
      expect(comparison.displayText, 'Right around your usual 6');
    });

    test('shows building baseline message for unknown direction', () {
      final comparison = BaselineComparison.fromScore(7, null);
      expect(
        comparison.displayText,
        'Your first check-ins are building your baseline',
      );
    });

    test('rounds baseline in display text', () {
      final comparison = BaselineComparison.fromScore(9, 5.7);
      expect(comparison.displayText, 'Higher than your usual 6');
    });
  });

  group('BaselineComparison equality', () {
    test('equal comparisons are equal', () {
      final a = BaselineComparison.fromScore(7, 6.0);
      final b = BaselineComparison.fromScore(7, 6.0);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('different comparisons are not equal', () {
      final a = BaselineComparison.fromScore(7, 6.0);
      final b = BaselineComparison.fromScore(4, 6.0);
      expect(a, isNot(equals(b)));
    });

    test('toString includes fields', () {
      final comparison = BaselineComparison.fromScore(7, 6.0);
      expect(comparison.toString(), contains('baseline'));
      expect(comparison.toString(), contains('delta'));
      expect(comparison.toString(), contains('direction'));
    });
  });
}
