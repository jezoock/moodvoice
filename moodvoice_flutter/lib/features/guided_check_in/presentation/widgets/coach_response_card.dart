import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Coach response card showing adaptive tone response (Story 1.8, Task 6)
/// Per AC #5: Demonstrates the "quiet coach" personality
/// Styled per tone level (standard/neutral/clinical)
class CoachResponseCard extends StatelessWidget {
  const CoachResponseCard({
    required this.response,
    required this.toneLevel,
    super.key,
  });

  final String response;
  final String toneLevel;

  Color _getBorderColor() {
    return switch (toneLevel) {
      'standard' => AppColors.toneStandardPrimary,
      'neutral' => AppColors.toneNeutralPrimary,
      'clinical' => AppColors.toneClinicalPrimary,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Coach insight. $response',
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
          ],
        ),
      ),
    );
  }
}
