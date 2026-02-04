import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/consent/data/consent_repository.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_state.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for SharedPreferences instance (Story 1.4, Task 4)
/// Must be overridden in tests or initialized at app startup
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden with an instance',
  );
});

/// Provider for ConsentRepository (Story 1.4, Task 4)
/// Manages consent persistence
final consentRepositoryProvider = Provider<ConsentRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ConsentRepository(prefs);
});

/// StateNotifierProvider for consent UI state (Story 1.4, Task 4)
/// Manages: preference selection, checkbox state, submitting state
final consentStateProvider =
    StateNotifierProvider<ConsentNotifier, ConsentState>((ref) {
  return ConsentNotifier();
});

/// Provider checking if valid consent exists (Story 1.4, Task 4)
/// Used for consent gating - voice processing cannot proceed without valid consent
final hasValidConsentProvider = Provider<bool>((ref) {
  final repository = ref.watch(consentRepositoryProvider);
  return repository.hasValidConsent;
});

/// FutureProvider for current processing preference (Story 1.4, Task 4)
/// Returns null if no consent has been granted
final processingPreferenceProvider =
    FutureProvider<ProcessingPreference?>((ref) async {
  final repository = ref.watch(consentRepositoryProvider);
  return repository.getProcessingPreference();
});

/// Family provider to grant consent with specific preference (Story 1.4, Task 4)
/// Saves consent and returns the ConsentRecord
final grantConsentProvider =
    FutureProvider.family<ConsentRecord, ProcessingPreference>(
  (ref, preference) async {
    final repository = ref.read(consentRepositoryProvider);
    final record = ConsentRecord.now(preference: preference);
    await repository.saveConsent(record);
    // Invalidate dependent providers to reflect new state
    ref.invalidate(hasValidConsentProvider);
    ref.invalidate(processingPreferenceProvider);
    return record;
  },
);
