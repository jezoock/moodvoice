import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/research_consent_state.dart';

/// StateNotifier for research consent UI state (Story 1.5, Task 3)
/// Manages: opt-in/out choice, submitting state
class ResearchConsentNotifier extends StateNotifier<ResearchConsentState> {
  ResearchConsentNotifier() : super(const ResearchConsentState());

  /// User opts in to research contribution
  void optIn() {
    state = state.copyWith(
      hasChosen: true,
      isOptedIn: true,
      clearError: true,
    );
  }

  /// User opts out of research contribution
  void optOut() {
    state = state.copyWith(
      hasChosen: true,
      isOptedIn: false,
      clearError: true,
    );
  }

  /// Set submitting state
  void setSubmitting({required bool value}) {
    state = state.copyWith(isSubmitting: value);
  }

  /// Set error message
  void setError(String? error) {
    state = state.copyWith(
      error: error,
      clearError: error == null,
    );
  }

  /// Reset to initial state
  void reset() {
    state = const ResearchConsentState();
  }
}
