import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';

/// Readiness Score value object (Story 1.8)
/// Per UX spec: Readiness Score (1-10) prominent and immediate display
/// Per architecture: Score on 1-10 scale with visual neuromorphic design
class ReadinessScore {
  ReadinessScore({required this.value}) {
    if (value < 1 || value > 10) {
      throw ArgumentError(
        'ReadinessScore value must be between 1 and 10, got $value',
      );
    }
  }
  final int value;

  /// Tone level mapped from score
  /// Standard (6-10), Neutral (3-5), Clinical (1-2)
  ToneLevel get toneLevel {
    if (value >= 6) return ToneLevel.standard;
    if (value >= 3) return ToneLevel.neutral;
    return ToneLevel.clinical;
  }

  /// Human-readable label for this score
  String get label {
    return switch (value) {
      10 => 'Thriving',
      9 => 'Energized',
      8 => 'Feeling Good',
      7 => 'Steady',
      6 => 'Okay',
      5 => 'Mixed',
      4 => 'Low Energy',
      3 => 'Struggling',
      2 => 'Tough Day',
      1 => 'Need Support',
      _ => 'Unknown',
    };
  }

  /// Brief description for the score
  String get description {
    return switch (value) {
      10 || 9 => "You're radiating positive energy today.",
      8 || 7 => 'You seem grounded and ready to take things on.',
      6 => "You're in a stable place right now.",
      5 => 'A mix of things going on today.',
      4 || 3 => "It sounds like today's been a bit heavy.",
      2 || 1 => 'I can tell things feel really hard right now.',
      _ => '',
    };
  }

  /// Color for the score display
  Color get color => AppColors.getReadinessColor(value);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ReadinessScore) return false;
    return value == other.value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'ReadinessScore(value: $value, label: $label)';
}
