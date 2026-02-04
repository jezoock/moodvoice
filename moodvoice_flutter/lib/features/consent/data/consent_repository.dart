import 'dart:convert';

import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/research_consent_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repository for persisting biometric consent (Story 1.4)
/// Per architecture: Dual storage - local cache + server sync queue
/// Uses SharedPreferences for quick consent check and full record storage
class ConsentRepository {
  ConsentRepository(this._prefs);

  /// Key for storing whether consent has been granted (quick boolean check)
  static const String _hasConsentKey = 'consent_has_valid';

  /// Key for storing the full consent record JSON
  static const String _consentRecordKey = 'consent_record';

  final SharedPreferences _prefs;

  /// Check if user has valid consent for voice processing
  /// Per AC #4: This gate must return true BEFORE any voice recording
  bool get hasValidConsent {
    return _prefs.getBool(_hasConsentKey) ?? false;
  }

  /// Save consent record
  /// Per AC #5: Stores locally AND queues for server sync
  /// Per AC #7: Includes timestamp for compliance
  Future<void> saveConsent(ConsentRecord record) async {
    // Store the full record as JSON
    final json = jsonEncode(record.toJson());
    await _prefs.setString(_consentRecordKey, json);

    // Store quick boolean flag for fast checks
    await _prefs.setBool(_hasConsentKey, true);

    // TODO: Queue for server sync (deferred - server not yet built)
    // Per architecture: Server record required for compliance audits
  }

  /// Get the current consent record, or null if no consent
  ConsentRecord? getConsent() {
    final json = _prefs.getString(_consentRecordKey);
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return ConsentRecord.fromJson(map);
    } on Exception {
      // Corrupted or invalid data - treat as no consent
      return null;
    }
  }

  /// Get the current processing preference, or null if no consent
  ProcessingPreference? getProcessingPreference() {
    return getConsent()?.preference;
  }

  /// Revoke consent (for future settings - Story 5.4)
  /// Per FR43: Users can modify processing preference at any time
  Future<void> revokeConsent() async {
    await _prefs.remove(_consentRecordKey);
    await _prefs.setBool(_hasConsentKey, false);

    // TODO: Queue revocation for server sync
  }

  // ============================================================
  // Research Consent Methods (Story 1.5)
  // Per FR35: Optional anonymized data contribution
  // ============================================================

  /// Key for storing whether research consent choice has been made
  static const String _hasResearchConsentKey = 'research_consent_has_choice';

  /// Key for storing the full research consent record JSON
  static const String _researchConsentRecordKey = 'research_consent_record';

  /// Save research consent choice
  /// Per AC #5: Stores choice and can be changed later
  Future<void> saveResearchConsent(ResearchConsentRecord record) async {
    // Store the full record as JSON
    final json = jsonEncode(record.toJson());
    await _prefs.setString(_researchConsentRecordKey, json);

    // Store boolean flag indicating user has made a choice
    await _prefs.setBool(_hasResearchConsentKey, true);
  }

  /// Get the current research consent record, or null if no choice made
  ResearchConsentRecord? getResearchConsent() {
    final json = _prefs.getString(_researchConsentRecordKey);
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return ResearchConsentRecord.fromJson(map);
    } on Exception {
      // Corrupted or invalid data - treat as no choice made
      return null;
    }
  }

  /// Check if user has made a research consent choice (opted in OR out)
  /// Per AC #5: User has made an explicit choice
  bool hasResearchConsent() {
    return _prefs.getBool(_hasResearchConsentKey) ?? false;
  }

  /// Check if user is opted in to research contribution
  /// Per FR35: Returns true only if user explicitly opted in
  /// Defaults to false (no contribution) if no choice made
  bool isResearchOptedIn() {
    final record = getResearchConsent();
    return record?.isOptedIn ?? false;
  }

  /// Withdraw research consent (for future settings - Story 5.5)
  /// Per FR44: Users can withdraw research consent at any time
  Future<void> withdrawResearchConsent() async {
    // Create new record with opted-out status
    final record = ResearchConsentRecord.optOut();
    await saveResearchConsent(record);
  }
}
