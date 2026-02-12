import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';

/// Coach response card showing adaptive tone response (Story 1.8, Task 6; enhanced Story 2.7)
/// Per AC #5: Demonstrates the "quiet coach" personality
/// Styled per tone level (standard/neutral/clinical)
/// Story 2.7: Neuromorphic styling, encouragement footer, tone-aware accessibility
class CoachResponseCard extends StatelessWidget {
  const CoachResponseCard({
    required this.response,
    required this.toneLevel,
    this.toneThemeData,
    super.key,
  });

  final String response;
  final String toneLevel;
  final ToneThemeData? toneThemeData;

  Color _getBorderColor() {
    return switch (toneLevel) {
      'standard' => AppColors.toneStandardPrimary,
      'neutral' => AppColors.toneNeutralPrimary,
      'clinical' => AppColors.toneClinicalPrimary,
      _ => AppColors.primary,
    };
  }

  List<BoxShadow> _getShadows() {
    if (toneThemeData == null) return [];

    final intensity = toneThemeData!.visualIntensity;
    final depth = 4.0 * intensity;
    return [
      BoxShadow(
        color: AppColors.shadowDark,
        offset: Offset(depth, depth),
        blurRadius: depth * 2,
      ),
      BoxShadow(
        color: AppColors.shadowLight,
        offset: Offset(-depth / 2, -depth / 2),
        blurRadius: depth,
      ),
    ];
  }

  String _getSemanticLabel() {
    if (toneThemeData != null) {
      return 'Coach insight at $toneLevel tone. $response ${toneThemeData!.encouragementPhrase}';
    }
    return 'Coach insight. $response';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _getSemanticLabel(),
      child: Container(
        key: const Key('coach_response_card'),
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(
              color: _getBorderColor(),
              width: 3,
            ),
          ),
          boxShadow: _getShadows(),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your quiet coach',
              style: AppTypography.labelMedium.copyWith(
                color: _getBorderColor(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              response,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            if (toneThemeData != null) ...[
              const SizedBox(height: 12),
              Text(
                toneThemeData!.encouragementPhrase,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
