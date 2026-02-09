import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repository for persisting Trusted Circle contacts (Story 1.6)
/// Per NFR13: Trusted Circle data encrypted with separate key
/// Uses FlutterSecureStorage for contact data, SharedPreferences for setup state
class TrustedCircleRepository {
  TrustedCircleRepository(this._prefs, this._secureStorage);

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  /// Key for storing whether setup has been completed or skipped
  static const String _setupStateKey = 'trusted_circle_setup_state';

  /// Key for storing encrypted contacts in secure storage
  static const String _contactsKey = 'trusted_circle_contacts';

  /// Setup state values
  static const String _stateSkipped = 'skipped';
  static const String _stateComplete = 'complete';

  /// Check if user has made a setup choice (completed or skipped)
  /// Used for routing - returns true if user has seen and interacted with setup
  bool hasTrustedCircleSetup() {
    final state = _prefs.getString(_setupStateKey);
    return state == _stateSkipped || state == _stateComplete;
  }

  /// Check if user skipped setup (may want to remind later)
  bool isSetupSkipped() {
    return _prefs.getString(_setupStateKey) == _stateSkipped;
  }

  /// Check if user completed setup with contacts
  bool isSetupComplete() {
    return _prefs.getString(_setupStateKey) == _stateComplete;
  }

  /// Save trusted contacts to secure storage
  /// Per NFR13: Contacts encrypted separately from other app data
  Future<void> saveTrustedContacts(List<TrustedContact> contacts) async {
    if (contacts.isEmpty) {
      // No contacts - remove from secure storage and mark as skipped
      await _secureStorage.delete(key: _contactsKey);
      await _prefs.setString(_setupStateKey, _stateSkipped);
      return;
    }

    // Serialize contacts to JSON
    final jsonList = contacts.map((c) => c.toJson()).toList();
    final jsonString = jsonEncode(jsonList);

    // Store encrypted in secure storage
    await _secureStorage.write(key: _contactsKey, value: jsonString);

    // Mark setup as complete
    await _prefs.setString(_setupStateKey, _stateComplete);
  }

  /// Get trusted contacts from secure storage
  /// Returns empty list if no contacts or decryption fails
  Future<List<TrustedContact>> getTrustedContacts() async {
    try {
      final jsonString = await _secureStorage.read(key: _contactsKey);
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }

      final jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList
          .map((json) => TrustedContact.fromJson(json as Map<String, dynamic>))
          .toList();
    } on Exception {
      // Decryption failed or corrupted data - return empty
      return [];
    }
  }

  /// Mark setup as skipped (user chose not to add contacts)
  /// Per AC #5: User can skip but is encouraged to complete
  Future<void> markSetupSkipped() async {
    await _prefs.setString(_setupStateKey, _stateSkipped);
  }

  /// Mark setup as complete (user added contacts)
  Future<void> markSetupComplete() async {
    await _prefs.setString(_setupStateKey, _stateComplete);
  }

  /// Clear all trusted circle data (for data deletion - Epic 5)
  Future<void> clearAllData() async {
    await _secureStorage.delete(key: _contactsKey);
    await _prefs.remove(_setupStateKey);
  }

  /// Update a single contact (for settings - Epic 5)
  Future<void> updateContact(TrustedContact updatedContact) async {
    final contacts = await getTrustedContacts();
    final index = contacts.indexWhere((c) => c.id == updatedContact.id);
    if (index != -1) {
      contacts[index] = updatedContact;
      await saveTrustedContacts(contacts);
    }
  }

  /// Remove a single contact (for settings - Epic 5)
  Future<void> removeContact(String contactId) async {
    final contacts = await getTrustedContacts();
    contacts.removeWhere((c) => c.id == contactId);
    await saveTrustedContacts(contacts);
  }

  /// Add a new contact (for settings - Epic 5)
  Future<void> addContact(TrustedContact contact) async {
    final contacts = await getTrustedContacts();
    if (contacts.length >= TrustedContactValidation.maxContacts) {
      throw Exception('Maximum of ${TrustedContactValidation.maxContacts} contacts allowed');
    }
    contacts.add(contact);
    await saveTrustedContacts(contacts);
  }
}
