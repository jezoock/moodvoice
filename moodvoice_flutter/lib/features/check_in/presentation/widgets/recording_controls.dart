import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Recording controls with stop, cancel, and silence-detected finish prompt
/// (Story 2.1, Task 6)
/// Per AC #3: Silence detected → offer to stop recording
/// Per AC #4: Stop button stops recording immediately
/// Per AC #6: Cancel at any point, audio file deleted
class RecordingControls extends StatelessWidget {
  const RecordingControls({
    required this.onStop,
    required this.onCancel,
    this.silenceDetected = false,
    super.key,
  });

  final VoidCallback onStop;
  final VoidCallback onCancel;
  final bool silenceDetected;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // "Done?" prompt when silence detected
        if (silenceDetected) ...[
          Text(
            'Done?',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSmall),
        ],

        // Stop button
        Semantics(
          label: 'Stop recording',
          button: true,
          child: GestureDetector(
            onTap: onStop,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error,
                boxShadow: [
                  const BoxShadow(
                    color: AppColors.shadowDark,
                    offset: Offset(2, 2),
                    blurRadius: 6,
                  ),
                  BoxShadow(
                    color: AppColors.error.withAlpha(60),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.stop,
                color: AppColors.textPrimary,
                size: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spacingMedium),

        // Cancel button
        TextButton(
          onPressed: onCancel,
          style: TextButton.styleFrom(
            minimumSize: const Size(
              AppTheme.minTouchTarget,
              AppTheme.minTouchTarget,
            ),
          ),
          child: Text(
            'Cancel',
            style: AppTypography.buttonMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
