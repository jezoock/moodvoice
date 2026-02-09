import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/coach_response_card.dart';

/// Readiness score display with large score, label, and coach response
/// (Story 1.8, Task 6)
/// Per AC #5: User receives Readiness Score (1-10) with explanation
class ReadinessScoreDisplay extends StatelessWidget {
  const ReadinessScoreDisplay({
    required this.score,
    required this.emotionDetected,
    required this.coachResponse,
    super.key,
  });

  final int score;
  final String emotionDetected;
  final String coachResponse;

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

  @override
  Widget build(BuildContext context) {
    final scoreColor = AppColors.getReadinessColor(score);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Score display
          Semantics(
            label: 'Readiness score: $score out of 10',
            excludeSemantics: true,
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
          const SizedBox(height: 8),

          // Score label
          Text(
            _scoreLabel,
            style: AppTypography.emotionLabel.copyWith(
              color: scoreColor,
            ),
          ),
          const SizedBox(height: 24),

          // Coach response card
          CoachResponseCard(
            response: coachResponse,
            toneLevel: _toneLevel,
          ),
        ],
      ),
    );
  }
}
