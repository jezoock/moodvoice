import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Tutorial overlay for guided first check-in (Story 1.8, Task 4)
/// Per AC #1: Step-by-step guidance overlaid on the check-in screen
/// Steps: (1) "Speak naturally" → (2) "We're listening" → (3) "Your results"
class TutorialOverlay extends StatefulWidget {
  const TutorialOverlay({
    required this.onDismiss,
    super.key,
  });

  final VoidCallback onDismiss;

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  int _currentStep = 0;

  static const _steps = [
    _TutorialStep(
      title: 'Speak naturally about how you feel',
      description:
          "There's no right or wrong way to express yourself. Just talk about your day, your mood, or whatever comes to mind.",
      buttonLabel: 'Got it',
    ),
    _TutorialStep(
      title: "We're listening...",
      description:
          "MoodVoice analyzes your voice patterns — not just your words — to understand how you're feeling.",
      buttonLabel: 'Next',
    ),
    _TutorialStep(
      title: 'Your results',
      description:
          "You'll receive a Readiness Score (1-10) with personalized insights from your quiet coach.",
      buttonLabel: 'Start',
    ),
  ];

  void _advanceStep() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      widget.onDismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentStep];

    return DecoratedBox(
      key: const Key('tutorial_overlay_background'),
      decoration: BoxDecoration(
        color: AppColors.background.withAlpha(204), // ~80% opacity
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Container(
              key: const Key('tutorial_instruction_card'),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Step indicator
                  Semantics(
                    label: 'Step ${_currentStep + 1} of ${_steps.length}',
                    child: Text(
                      'Step ${_currentStep + 1} of ${_steps.length}',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Step title
                  Text(
                    step.title,
                    style: AppTypography.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),

                  // Step description
                  Text(
                    step.description,
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Action button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _advanceStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        step.buttonLabel,
                        style: AppTypography.buttonLarge,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TutorialStep {
  const _TutorialStep({
    required this.title,
    required this.description,
    required this.buttonLabel,
  });

  final String title;
  final String description;
  final String buttonLabel;
}
