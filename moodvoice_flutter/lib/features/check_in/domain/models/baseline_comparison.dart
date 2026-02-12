import 'package:meta/meta.dart';

/// Direction of score compared to baseline (Story 2.6)
enum BaselineDirection {
  above,
  at,
  below,
  unknown,
}

/// Comparison of current readiness score to personal baseline (Story 2.6, Task 1)
/// Per FR9: Personal baseline comparison (not generic averages)
@immutable
class BaselineComparison {
  const BaselineComparison({
    required this.baseline,
    required this.delta,
    required this.direction,
  });

  /// Create a comparison from a current score and baseline value
  factory BaselineComparison.fromScore(int currentScore, double? baseline) {
    if (baseline == null) {
      return const BaselineComparison(
        baseline: null,
        delta: 0,
        direction: BaselineDirection.unknown,
      );
    }

    final delta = currentScore - baseline;
    final BaselineDirection direction;
    if (delta > 0.5) {
      direction = BaselineDirection.above;
    } else if (delta < -0.5) {
      direction = BaselineDirection.below;
    } else {
      direction = BaselineDirection.at;
    }

    return BaselineComparison(
      baseline: baseline,
      delta: delta,
      direction: direction,
    );
  }

  /// User's rolling average baseline (null if insufficient data)
  final double? baseline;

  /// Current score minus baseline
  final double delta;

  /// Whether current score is above, at, or below baseline
  final BaselineDirection direction;

  /// Human-readable comparison text for display
  String get displayText {
    return switch (direction) {
      BaselineDirection.above =>
        'Higher than your usual ${baseline!.round()}',
      BaselineDirection.below =>
        'Lower than your usual ${baseline!.round()}',
      BaselineDirection.at =>
        'Right around your usual ${baseline!.round()}',
      BaselineDirection.unknown =>
        'Your first check-ins are building your baseline',
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BaselineComparison) return false;
    return baseline == other.baseline &&
        delta == other.delta &&
        direction == other.direction;
  }

  @override
  int get hashCode => Object.hash(baseline, delta, direction);

  @override
  String toString() =>
      'BaselineComparison(baseline: $baseline, delta: $delta, direction: $direction)';
}
