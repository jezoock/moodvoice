/// Onboarding steps for the welcome flow (Story 1.3)
/// Per UX spec: Build trust and understanding BEFORE asking for biometric consent
enum OnboardingStep {
  /// Welcome screen - "Quiet Coach" concept introduction
  welcome,

  /// Voice analysis explanation - how MoodVoice understands emotions
  voiceExplanation,

  /// Edge vs Cloud processing explanation - privacy choices
  processingExplanation,
}

extension OnboardingStepExtension on OnboardingStep {
  /// Get the step number (1-indexed for display)
  int get stepNumber => index + 1;

  /// Total number of onboarding steps
  static int get totalSteps => OnboardingStep.values.length;

  /// Get the next step, or null if this is the last step
  OnboardingStep? get next {
    final nextIndex = index + 1;
    if (nextIndex >= OnboardingStep.values.length) return null;
    return OnboardingStep.values[nextIndex];
  }

  /// Get the previous step, or null if this is the first step
  OnboardingStep? get previous {
    final prevIndex = index - 1;
    if (prevIndex < 0) return null;
    return OnboardingStep.values[prevIndex];
  }

  /// Check if this is the first step
  bool get isFirst => index == 0;

  /// Check if this is the last step
  bool get isLast => index == OnboardingStep.values.length - 1;

  /// Route path for this step
  String get routePath {
    return switch (this) {
      OnboardingStep.welcome => '/onboarding/welcome',
      OnboardingStep.voiceExplanation => '/onboarding/voice-analysis',
      OnboardingStep.processingExplanation => '/onboarding/processing',
    };
  }
}
