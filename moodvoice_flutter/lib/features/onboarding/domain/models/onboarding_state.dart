import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';

/// State for the onboarding flow (Story 1.3)
/// Tracks current step, completed steps, and navigation ability
class OnboardingProgress {
  final OnboardingStep currentStep;
  final Set<OnboardingStep> completedSteps;
  final bool hasViewedCurrentStep;

  const OnboardingProgress({
    required this.currentStep,
    required this.completedSteps,
    required this.hasViewedCurrentStep,
  });

  /// Initial state - start at welcome screen
  factory OnboardingProgress.initial() => const OnboardingProgress(
        currentStep: OnboardingStep.welcome,
        completedSteps: {},
        hasViewedCurrentStep: false,
      );

  /// Check if user can proceed from current step
  /// User must view content before proceeding
  bool get canProceed => hasViewedCurrentStep;

  /// Check if all onboarding steps are complete
  bool get isComplete =>
      completedSteps.length == OnboardingStep.values.length;

  /// Check if user can go back
  bool get canGoBack => !currentStep.isFirst;

  /// Check if this is the last step
  bool get isLastStep => currentStep.isLast;

  /// Get the step after current, or null if at end
  OnboardingStep? get nextStep => currentStep.next;

  /// Get the step before current, or null if at start
  OnboardingStep? get previousStep => currentStep.previous;

  /// Create a copy with modifications
  OnboardingProgress copyWith({
    OnboardingStep? currentStep,
    Set<OnboardingStep>? completedSteps,
    bool? hasViewedCurrentStep,
  }) {
    return OnboardingProgress(
      currentStep: currentStep ?? this.currentStep,
      completedSteps: completedSteps ?? this.completedSteps,
      hasViewedCurrentStep: hasViewedCurrentStep ?? this.hasViewedCurrentStep,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! OnboardingProgress) return false;
    return currentStep == other.currentStep &&
        completedSteps.length == other.completedSteps.length &&
        completedSteps.containsAll(other.completedSteps) &&
        hasViewedCurrentStep == other.hasViewedCurrentStep;
  }

  @override
  int get hashCode => Object.hash(
        currentStep,
        Object.hashAllUnordered(completedSteps),
        hasViewedCurrentStep,
      );

  @override
  String toString() => 'OnboardingProgress('
      'currentStep: $currentStep, '
      'completedSteps: $completedSteps, '
      'hasViewedCurrentStep: $hasViewedCurrentStep)';
}
