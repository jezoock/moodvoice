import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

/// UI state for the consent flow (Story 1.4)
/// Tracks user selection, checkbox state, and submission status
class ConsentState {
  const ConsentState({
    this.selectedPreference,
    this.isCheckboxChecked = false,
    this.isSubmitting = false,
    this.error,
  });

  /// Create initial empty state
  factory ConsentState.initial() => const ConsentState();

  /// Currently selected processing preference, or null if none selected
  final ProcessingPreference? selectedPreference;

  /// Whether the consent checkbox is checked
  final bool isCheckboxChecked;

  /// Whether consent is being submitted/saved
  final bool isSubmitting;

  /// Error message if submission failed, or null
  final String? error;

  /// Check if user can proceed (submit consent)
  /// Per AC #6: User cannot proceed without making explicit choice
  /// Requires: preference selected AND checkbox checked AND not submitting
  bool get canProceed =>
      selectedPreference != null && isCheckboxChecked && !isSubmitting;

  /// Check if a preference has been selected
  bool get hasSelection => selectedPreference != null;

  /// Check if edge processing is selected
  bool get isEdgeSelected => selectedPreference == ProcessingPreference.edge;

  /// Check if cloud processing is selected
  bool get isCloudSelected => selectedPreference == ProcessingPreference.cloud;

  /// Check if there's an error
  bool get hasError => error != null && error!.isNotEmpty;

  /// Create a copy with modified fields
  ConsentState copyWith({
    ProcessingPreference? selectedPreference,
    bool? isCheckboxChecked,
    bool? isSubmitting,
    String? error,
    bool clearPreference = false,
    bool clearError = false,
  }) {
    return ConsentState(
      selectedPreference: clearPreference
          ? null
          : (selectedPreference ?? this.selectedPreference),
      isCheckboxChecked: isCheckboxChecked ?? this.isCheckboxChecked,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ConsentState) return false;
    return selectedPreference == other.selectedPreference &&
        isCheckboxChecked == other.isCheckboxChecked &&
        isSubmitting == other.isSubmitting &&
        error == other.error;
  }

  @override
  int get hashCode => Object.hash(
        selectedPreference,
        isCheckboxChecked,
        isSubmitting,
        error,
      );

  @override
  String toString() => 'ConsentState('
      'selectedPreference: ${selectedPreference?.name}, '
      'isCheckboxChecked: $isCheckboxChecked, '
      'isSubmitting: $isSubmitting, '
      'error: $error)';
}
