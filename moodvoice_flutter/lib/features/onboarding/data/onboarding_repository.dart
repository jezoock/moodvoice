import 'package:shared_preferences/shared_preferences.dart';

/// Repository for persisting onboarding progress (Story 1.3)
/// Uses SharedPreferences for simple flag storage
class OnboardingRepository {
  static const String _welcomeFlowCompleteKey = 'onboarding_welcome_complete';

  final SharedPreferences _prefs;

  OnboardingRepository(this._prefs);

  /// Check if the welcome flow (Story 1.3) is complete
  bool get isWelcomeFlowComplete {
    return _prefs.getBool(_welcomeFlowCompleteKey) ?? false;
  }

  /// Mark the welcome flow as complete
  /// Called when user reaches the consent screen (Story 1.4)
  Future<void> markWelcomeFlowComplete() async {
    await _prefs.setBool(_welcomeFlowCompleteKey, true);
  }

  /// Reset onboarding progress (for testing or re-onboarding)
  Future<void> resetProgress() async {
    await _prefs.remove(_welcomeFlowCompleteKey);
  }
}
