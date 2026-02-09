import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_circle_setup_state.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';

/// StateNotifier for managing Trusted Circle setup flow (Story 1.6)
/// Manages the list of pending contacts and submission state
class TrustedCircleSetupNotifier extends StateNotifier<TrustedCircleSetupState> {
  TrustedCircleSetupNotifier() : super(const TrustedCircleSetupState());

  /// Add a new contact to the pending list
  /// Returns false if max contacts (3) already reached
  bool addContact(TrustedContact contact) {
    if (!state.canAddContact) return false;

    state = state.copyWith(
      contacts: [...state.contacts, contact],
      isSkipped: false, // Adding a contact un-skips
      clearError: true,
    );
    return true;
  }

  /// Update an existing contact at the given index
  void updateContact(int index, TrustedContact updatedContact) {
    if (index < 0 || index >= state.contacts.length) return;

    final newContacts = List<TrustedContact>.from(state.contacts);
    newContacts[index] = updatedContact;

    state = state.copyWith(
      contacts: newContacts,
      clearError: true,
    );
  }

  /// Update a contact by its ID
  void updateContactById(String id, TrustedContact updatedContact) {
    final index = state.contacts.indexWhere((c) => c.id == id);
    if (index != -1) {
      updateContact(index, updatedContact);
    }
  }

  /// Remove a contact at the given index
  void removeContact(int index) {
    if (index < 0 || index >= state.contacts.length) return;

    final newContacts = List<TrustedContact>.from(state.contacts)
      ..removeAt(index);

    state = state.copyWith(
      contacts: newContacts,
      clearError: true,
    );
  }

  /// Remove a contact by its ID
  void removeContactById(String id) {
    final index = state.contacts.indexWhere((c) => c.id == id);
    if (index != -1) {
      removeContact(index);
    }
  }

  /// Mark as skipped (user chose not to add contacts now)
  void skip() {
    state = state.copyWith(
      isSkipped: true,
      clearError: true,
    );
  }

  /// Set submitting state (while saving)
  void setSubmitting({required bool value}) {
    state = state.copyWith(isSubmitting: value);
  }

  /// Set error message (pass null to clear error)
  void setError(String? error) {
    state = state.copyWith(
      error: error,
      clearError: error == null,
    );
  }

  /// Mark as complete (after successful save)
  void markComplete() {
    state = state.copyWith(
      isComplete: true,
      isSubmitting: false,
      clearError: true,
    );
  }

  /// Reset to initial state
  void reset() {
    state = const TrustedCircleSetupState();
  }

  /// Load existing contacts (for editing in settings)
  void loadContacts(List<TrustedContact> contacts) {
    state = state.copyWith(
      contacts: contacts,
      clearError: true,
    );
  }
}
