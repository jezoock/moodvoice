import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/coach_response_card.dart';

/// Readiness score display with large score, label, and coach response
/// (Story 1.8, Task 6; extended Story 2.4 with nuance display; extended Story 2.6 with baseline)
/// Per AC #5: User receives Readiness Score (1-10) with explanation
/// Per FR9 (Story 2.6): Score compared to personal baseline
/// Per Story 2.7: Tone theme integration for adaptive visual intensity
class ReadinessScoreDisplay extends StatelessWidget {
  const ReadinessScoreDisplay({
    required this.score,
    required this.emotionDetected,
    required this.coachResponse,
    this.secondaryEmotions = const [],
    this.intensity = 'moderate',
    this.confidence = 0.7,
    this.baseline,
    this.baselineDirection = BaselineDirection.unknown,
    this.baselineDisplayText,
    this.toneThemeData,
    super.key,
  });

  final int score;
  final String emotionDetected;
  final String coachResponse;
  final List<String> secondaryEmotions;
  final String intensity;
  final double confidence;

  /// User's calculated baseline (null if no history) (Story 2.6)
  final double? baseline;

  /// Direction of score vs baseline (Story 2.6)
  final BaselineDirection baselineDirection;

  /// Pre-computed display text from BaselineComparison (Story 2.6)
  final String? baselineDisplayText;

  /// Optional tone theme data for adaptive visual intensity (Story 2.7)
  final ToneThemeData? toneThemeData;

  String get _scoreLabel {
    return switch (score) {
      10 => 'Thriving',
      9 => 'Energized',
      8 => 'Feeling Good',
      7 => 'Steady',
      6 => 'Okay',
      5 => 'Okay',
      4 => 'Mixed',
      3 => 'Low Energy',
      2 => 'Struggling',
      1 => 'Need Support',
      _ => 'Unknown',
    };
  }

  String get _toneLevel {
    if (score >= 6) return 'standard';
    if (score >= 3) return 'neutral';
    return 'clinical';
  }

  String get _confidencePercent => '${(confidence * 100).round()}%';

  String get _intensityLabel {
    return switch (intensity) {
      'strong' => 'Strong',
      'moderate' => 'Moderate',
      'mild' => 'Mild',
      _ => 'Moderate',
    };
  }

  /// Glow opacity varies by tone level for adaptive visual intensity (Story 2.6, 2.7)
  /// When toneThemeData is available, uses visualIntensity for calculation.
  double get _glowOpacity {
    if (toneThemeData != null) {
      // Scale: visualIntensity 1.0 → 0.3, 0.75 → 0.15, 0.6 → 0.08
      return 0.08 + (toneThemeData!.visualIntensity - 0.6) * 0.55;
    }
    if (score >= 6) return 0.3; // Standard: full glow
    if (score >= 3) return 0.15; // Neutral: reduced
    return 0.08; // Clinical: minimal
  }

  @override
  Widget build(BuildContext context) {
    final scoreColor = AppColors.getReadinessColor(score);
    final baselineText = baselineDisplayText;

    // Build semantics label including baseline
    final semanticsLabel = baselineText != null
        ? 'Readiness score: $score out of 10, $baselineText'
        : 'Readiness score: $score out of 10';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Score circle with neuromorphic styling (Story 2.6)
          Semantics(
            label: semanticsLabel,
            excludeSemantics: true,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.backgroundCard,
                border: Border.all(
                  color: scoreColor.withOpacity(0.3),
                  width: 3,
                ),
                boxShadow: [
                  // Neuromorphic dark shadow (bottom-right)
                  const BoxShadow(
                    color: AppColors.shadowDark,
                    offset: Offset(6, 6),
                    blurRadius: 12,
                  ),
                  // Neuromorphic light highlight (top-left)
                  const BoxShadow(
                    color: AppColors.highlightSubtle,
                    offset: Offset(-4, -4),
                    blurRadius: 10,
                  ),
                  // Score-colored glow (adaptive intensity)
                  BoxShadow(
                    color: scoreColor.withOpacity(_glowOpacity),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$score',
                        style: AppTypography.readinessScore.copyWith(
                          color: scoreColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '/ 10',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Score label
          Text(
            _scoreLabel,
            style: AppTypography.emotionLabel.copyWith(
              color: scoreColor,
            ),
          ),

          // Baseline comparison indicator (Story 2.6)
          if (baselineText != null) ...[
            const SizedBox(height: 8),
            Semantics(
              label: baselineText,
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDirectionIndicator(scoreColor),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      baselineText,
                      style: AppTypography.bodySmall.copyWith(
                        color: _baselineTextColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Primary emotion with confidence (Story 2.4)
          Semantics(
            label:
                '$_intensityLabel intensity $emotionDetected, $_confidencePercent confidence',
            excludeSemantics: true,
            child: Text(
              "I'm hearing $emotionDetected energy ($_confidencePercent)",
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),

          // Intensity indicator (Story 2.4)
          const SizedBox(height: 8),
          Semantics(
            label: '$_intensityLabel intensity',
            excludeSemantics: true,
            child: Text(
              '$_intensityLabel intensity',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),

          // Secondary emotions (Story 2.4)
          if (secondaryEmotions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Semantics(
              label:
                  'Also sensing: ${secondaryEmotions.join(', ')}',
              excludeSemantics: true,
              child: Text(
                'Also sensing: ${secondaryEmotions.join(', ')}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Coach response card (Story 2.7: passes toneThemeData for adaptive styling)
          CoachResponseCard(
            response: coachResponse,
            toneLevel: _toneLevel,
            toneThemeData: toneThemeData,
          ),
        ],
      ),
    );
  }

  /// Arrow/dot indicator for baseline direction
  Widget _buildDirectionIndicator(Color scoreColor) {
    switch (baselineDirection) {
      case BaselineDirection.above:
        return Icon(
          Icons.arrow_upward,
          size: 16,
          color: AppColors.readinessHigh,
        );
      case BaselineDirection.below:
        return Icon(
          Icons.arrow_downward,
          size: 16,
          color: AppColors.readinessLow,
        );
      case BaselineDirection.at:
      case BaselineDirection.unknown:
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.textTertiary,
          ),
        );
    }
  }

  /// Text color for baseline comparison
  Color get _baselineTextColor {
    switch (baselineDirection) {
      case BaselineDirection.above:
        return AppColors.readinessHigh;
      case BaselineDirection.below:
        return AppColors.readinessLow;
      case BaselineDirection.at:
        return AppColors.textSecondary;
      case BaselineDirection.unknown:
        return AppColors.textTertiary;
    }
  }
}
