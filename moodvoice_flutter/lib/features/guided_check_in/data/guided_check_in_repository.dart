import 'dart:convert';

import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repository for persisting first check-in result and onboarding completion (Story 1.8)
/// Per FR39: Guided first check-in during onboarding
/// Per AC #7: Onboarding marked complete after first check-in
class GuidedCheckInRepository {
  GuidedCheckInRepository(this._prefs);

  static const String _firstCheckInCompleteKey = 'first_check_in_complete';
  static const String _firstCheckInResultKey = 'first_check_in_result';
  static const String _onboardingCompleteKey = 'onboarding_fully_complete';

  final SharedPreferences _prefs;

  /// Check if user has completed their first check-in
  /// Used for navigation guard
  bool hasCompletedFirstCheckIn() {
    return _prefs.getBool(_firstCheckInCompleteKey) ?? false;
  }

  /// Check if full onboarding is complete
  bool isOnboardingComplete() {
    return _prefs.getBool(_onboardingCompleteKey) ?? false;
  }

  /// Save the first check-in result
  Future<void> saveFirstCheckInResult(CheckInResult result) async {
    final json = jsonEncode(result.toJson());
    await _prefs.setString(_firstCheckInResultKey, json);
    await _prefs.setBool(_firstCheckInCompleteKey, true);
  }

  /// Get the first check-in result, or null if none exists
  CheckInResult? getFirstCheckInResult() {
    final json = _prefs.getString(_firstCheckInResultKey);
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return CheckInResult.fromJson(map);
    } on Exception {
      return null;
    }
  }

  /// Mark onboarding as fully complete
  Future<void> markOnboardingComplete() async {
    await _prefs.setBool(_onboardingCompleteKey, true);
  }

  /// Clear first check-in data (for testing or re-onboarding)
  Future<void> clearFirstCheckIn() async {
    await _prefs.remove(_firstCheckInResultKey);
    await _prefs.setBool(_firstCheckInCompleteKey, false);
    await _prefs.setBool(_onboardingCompleteKey, false);
  }
}
