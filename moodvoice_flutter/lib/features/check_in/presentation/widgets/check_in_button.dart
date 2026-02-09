import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Large prominent check-in button for the home screen (Story 2.1, Task 4)
/// 80dp mic button with neuromorphic styling and "Check In" label
/// Per AC #1: Tap navigates to VoiceCheckInScreen
/// Per AC #7: 48dp+ touch target (exceeds WCAG minimum)
class CheckInButton extends StatelessWidget {
  const CheckInButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Start voice check-in',
      button: true,
      child: GestureDetector(
        onTap: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withAlpha(76),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                  const BoxShadow(
                    color: AppColors.shadowDark,
                    offset: Offset(4, 4),
                    blurRadius: 8,
                  ),
                  const BoxShadow(
                    color: AppColors.shadowLight,
                    offset: Offset(-2, -2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.mic,
                color: AppColors.textPrimary,
                size: 36,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            const Text(
              'Check In',
              style: AppTypography.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}
