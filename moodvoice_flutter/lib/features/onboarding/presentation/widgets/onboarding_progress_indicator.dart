import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';

/// Progress indicator for onboarding flow (Story 1.3, Task 5.2)
/// AC #5: Shows current progress through onboarding
/// AC #6: Accessible - announces current step to screen readers
class OnboardingProgressIndicator extends StatelessWidget {
  const OnboardingProgressIndicator({
    super.key,
    required this.currentStep,
    required this.completedSteps,
  });
  final OnboardingStep currentStep;
  final Set<OnboardingStep> completedSteps;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Step ${currentStep.stepNumber} of ${OnboardingStepExtension.totalSteps}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Step counter text
          Text(
            'Step ${currentStep.stepNumber} of ${OnboardingStepExtension.totalSteps}',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          // Dot indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: OnboardingStep.values.map((step) {
              final isCompleted = completedSteps.contains(step);
              final isCurrent = step == currentStep;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _StepDot(
                  isCompleted: isCompleted,
                  isCurrent: isCurrent,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Individual step indicator dot
class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.isCompleted,
    required this.isCurrent,
  });
  final bool isCompleted;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    final double size;

    if (isCurrent) {
      backgroundColor = AppColors.primary;
      size = 12;
    } else if (isCompleted) {
      backgroundColor = AppColors.primary.withOpacity(0.5);
      size = 10;
    } else {
      backgroundColor = AppColors.textTertiary;
      size = 8;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: isCompleted && !isCurrent
          ? const Icon(
              Icons.check,
              size: 8,
              color: AppColors.textPrimary,
            )
          : null,
    );
  }
}
