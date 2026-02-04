import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_state.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

/// StateNotifier for managing consent UI state (Story 1.4, Task 4)
/// Manages: preference selection, checkbox state, submitting state
class ConsentNotifier extends StateNotifier<ConsentState> {
  ConsentNotifier() : super(const ConsentState());

  /// Select edge (on-device) processing preference
  void selectEdge() {
    state = state.copyWith(selectedPreference: ProcessingPreference.edge);
  }

  /// Select cloud processing preference
  void selectCloud() {
    state = state.copyWith(selectedPreference: ProcessingPreference.cloud);
  }

  /// Toggle the consent checkbox
  void toggleCheckbox() {
    state = state.copyWith(isCheckboxChecked: !state.isCheckboxChecked);
  }

  /// Set submitting state during consent save
  void setSubmitting({required bool value}) {
    state = state.copyWith(isSubmitting: value);
  }

  /// Set error message
  void setError(String? error) {
    state = state.copyWith(error: error, clearError: error == null);
  }

  /// Reset to initial state
  void reset() {
    state = const ConsentState();
  }
}
