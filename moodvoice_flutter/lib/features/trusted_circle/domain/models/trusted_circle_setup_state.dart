import 'package:flutter/foundation.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';

/// UI state for the Trusted Circle setup flow (Story 1.6)
/// Manages the list of pending contacts and submission state
@immutable
class TrustedCircleSetupState {
  const TrustedCircleSetupState({
    this.contacts = const [],
    this.isComplete = false,
    this.isSkipped = false,
    this.isSubmitting = false,
    this.error,
  });

  /// List of contacts being configured (max 3)
  final List<TrustedContact> contacts;

  /// Whether setup has been completed (contacts saved)
  final bool isComplete;

  /// Whether user chose to skip setup
  final bool isSkipped;

  /// Whether currently saving to storage
  final bool isSubmitting;

  /// Error message if save failed
  final String? error;

  /// Whether user can proceed (has made a choice)
  bool get canProceed =>
      (contacts.isNotEmpty || isSkipped) && !isSubmitting && !isComplete;

  /// Whether user can add more contacts (max 3)
  bool get canAddContact =>
      contacts.length < TrustedContactValidation.maxContacts;

  /// Whether the contact list is empty
  bool get isEmpty => contacts.isEmpty;

  /// Number of contacts configured
  int get contactCount => contacts.length;

  /// Create a copy with modified fields
  TrustedCircleSetupState copyWith({
    List<TrustedContact>? contacts,
    bool? isComplete,
    bool? isSkipped,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
  }) {
    return TrustedCircleSetupState(
      contacts: contacts ?? this.contacts,
      isComplete: isComplete ?? this.isComplete,
      isSkipped: isSkipped ?? this.isSkipped,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TrustedCircleSetupState) return false;
    return listEquals(contacts, other.contacts) &&
        isComplete == other.isComplete &&
        isSkipped == other.isSkipped &&
        isSubmitting == other.isSubmitting &&
        error == other.error;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(contacts),
        isComplete,
        isSkipped,
        isSubmitting,
        error,
      );

  @override
  String toString() => 'TrustedCircleSetupState('
      'contacts: ${contacts.length}, '
      'isComplete: $isComplete, '
      'isSkipped: $isSkipped, '
      'isSubmitting: $isSubmitting, '
      'error: $error)';
}
