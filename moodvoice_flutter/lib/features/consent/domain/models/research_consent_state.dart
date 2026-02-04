import 'package:flutter/foundation.dart';

/// UI state for the research consent flow (Story 1.5)
/// Tracks user choice and submission status
@immutable
class ResearchConsentState {
  const ResearchConsentState({
    this.hasChosen = false,
    this.isOptedIn = false,
    this.isSubmitting = false,
    this.error,
  });

  /// Create initial empty state
  factory ResearchConsentState.initial() => const ResearchConsentState();

  /// Whether user has made a choice (opted in or out)
  final bool hasChosen;

  /// Whether user opted in to research contribution
  final bool isOptedIn;

  /// Whether consent is being submitted/saved
  final bool isSubmitting;

  /// Error message if submission failed, or null
  final String? error;

  /// Check if there's an error
  bool get hasError => error != null && error!.isNotEmpty;

  /// Check if user can proceed (has made a choice and not submitting)
  bool get canProceed => hasChosen && !isSubmitting;

  /// Create a copy with modified fields
  ResearchConsentState copyWith({
    bool? hasChosen,
    bool? isOptedIn,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
  }) {
    return ResearchConsentState(
      hasChosen: hasChosen ?? this.hasChosen,
      isOptedIn: isOptedIn ?? this.isOptedIn,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ResearchConsentState) return false;
    return hasChosen == other.hasChosen &&
        isOptedIn == other.isOptedIn &&
        isSubmitting == other.isSubmitting &&
        error == other.error;
  }

  @override
  int get hashCode => Object.hash(
        hasChosen,
        isOptedIn,
        isSubmitting,
        error,
      );

  @override
  String toString() => 'ResearchConsentState('
      'hasChosen: $hasChosen, '
      'isOptedIn: $isOptedIn, '
      'isSubmitting: $isSubmitting, '
      'error: $error)';
}
