import 'dart:convert';

import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/disclaimer_acknowledgment.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repository for persisting disclaimer acknowledgment (Story 1.7)
/// Per AC #3: Timestamp persisted locally and synced to server
/// Per AC #6: Users not shown disclaimers screen again after acknowledgment
class WellnessDisclaimersRepository {
  WellnessDisclaimersRepository(this._prefs);

  /// Key for quick boolean check (navigation guard optimization)
  static const String _hasAcknowledgedKey = 'disclaimers_acknowledged';

  /// Key for storing acknowledged version (for re-prompting on version change)
  static const String _versionKey = 'disclaimers_version';

  /// Key for storing the full acknowledgment record JSON
  static const String _recordKey = 'disclaimers_record';

  final SharedPreferences _prefs;

  /// Check if user has acknowledged any version of disclaimers
  /// Per AC #6: Quick check for navigation guard
  bool hasAcknowledgedDisclaimers() {
    return _prefs.getBool(_hasAcknowledgedKey) ?? false;
  }

  /// Check if user has acknowledged the current version of disclaimers
  /// Per Technical Notes: Version field allows re-prompting if disclaimers change
  bool hasAcknowledgedCurrentVersion() {
    if (!hasAcknowledgedDisclaimers()) return false;
    final savedVersion = _prefs.getString(_versionKey);
    return savedVersion == DisclaimerAcknowledgment.currentVersion;
  }

  /// Save disclaimer acknowledgment
  /// Per AC #3: Stores locally AND queues for server sync
  Future<void> saveDisclaimerAcknowledgment(
    DisclaimerAcknowledgment acknowledgment,
  ) async {
    // Store the full record as JSON
    final json = jsonEncode(acknowledgment.toJson());
    await _prefs.setString(_recordKey, json);

    // Store quick boolean flag for fast checks (navigation guard optimization)
    await _prefs.setBool(_hasAcknowledgedKey, true);

    // Store version separately for quick version check
    await _prefs.setString(_versionKey, acknowledgment.version);

    // TODO: Queue for server sync (deferred - server not yet built)
  }

  /// Get the current acknowledgment record, or null if none exists
  DisclaimerAcknowledgment? getDisclaimerAcknowledgment() {
    final json = _prefs.getString(_recordKey);
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return DisclaimerAcknowledgment.fromJson(map);
    } on Exception {
      // Corrupted or invalid data - treat as no acknowledgment
      return null;
    }
  }

  /// Clear acknowledgment (for testing or re-acknowledgment scenarios)
  Future<void> clearAcknowledgment() async {
    await _prefs.remove(_recordKey);
    await _prefs.setBool(_hasAcknowledgedKey, false);
    await _prefs.remove(_versionKey);
  }
}
