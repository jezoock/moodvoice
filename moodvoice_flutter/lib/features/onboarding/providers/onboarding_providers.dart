import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_state.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';

/// Onboarding state notifier (Story 1.3, Task 6)
/// AC #1: Manages welcome flow state
/// AC #5: Supports navigation between screens
/// AC #7: Tracks completion for routing
class OnboardingNotifier extends StateNotifier<OnboardingProgress> {
  OnboardingNotifier() : super(OnboardingProgress.initial());

  /// Mark the current step as viewed (enables Continue button)
  void markStepViewed() {
    state = state.copyWith(hasViewedCurrentStep: true);
  }

  /// Complete a step and advance to the next one
  void completeStep(OnboardingStep step) {
    final newCompletedSteps = {...state.completedSteps, step};
    final nextStep = step.next;

    state = state.copyWith(
      completedSteps: newCompletedSteps,
      currentStep: nextStep ?? state.currentStep,
      hasViewedCurrentStep: nextStep == null, // Keep viewed if staying on same step
    );
  }

  /// Navigate to the previous step
  void goToPreviousStep() {
    final previousStep = state.currentStep.previous;
    if (previousStep != null) {
      state = state.copyWith(
        currentStep: previousStep,
        hasViewedCurrentStep: true, // Already viewed when going back
      );
    }
  }

  /// Navigate to a specific step
  void goToStep(OnboardingStep step) {
    state = state.copyWith(
      currentStep: step,
      hasViewedCurrentStep: state.completedSteps.contains(step),
    );
  }

  /// Reset onboarding progress
  void reset() {
    state = OnboardingProgress.initial();
  }
}

/// Provider for onboarding state notifier
final onboardingNotifierProvider =
    StateNotifierProvider<OnboardingNotifier, OnboardingProgress>((ref) {
  return OnboardingNotifier();
});

/// Provider for current onboarding progress (read-only)
final onboardingProgressProvider = Provider<OnboardingProgress>((ref) {
  return ref.watch(onboardingNotifierProvider);
});

/// Provider for checking if onboarding is complete
final isOnboardingCompleteProvider = Provider<bool>((ref) {
  final progress = ref.watch(onboardingNotifierProvider);
  return progress.isComplete;
});

/// Provider for current step
final currentOnboardingStepProvider = Provider<OnboardingStep>((ref) {
  final progress = ref.watch(onboardingNotifierProvider);
  return progress.currentStep;
});

/// Provider for checking if user can proceed from current step
final canProceedProvider = Provider<bool>((ref) {
  final progress = ref.watch(onboardingNotifierProvider);
  return progress.canProceed;
});
