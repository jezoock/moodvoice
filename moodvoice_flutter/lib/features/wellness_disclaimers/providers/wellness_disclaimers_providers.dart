import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/data/crisis_hotlines_service.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/data/wellness_disclaimers_repository.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/crisis_hotline.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/disclaimer_acknowledgment.dart';

/// Provider for WellnessDisclaimersRepository (Story 1.7)
/// Manages disclaimer acknowledgment persistence
final wellnessDisclaimersRepositoryProvider =
    Provider<WellnessDisclaimersRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return WellnessDisclaimersRepository(prefs);
});

/// Provider checking if any disclaimer version has been acknowledged (Story 1.7)
/// Per AC #6: Quick check for navigation guard
final hasDisclaimersAcknowledgedProvider = Provider<bool>((ref) {
  final repository = ref.watch(wellnessDisclaimersRepositoryProvider);
  return repository.hasAcknowledgedDisclaimers();
});

/// Provider checking if current disclaimer version has been acknowledged (Story 1.7)
/// Per Technical Notes: Version check for re-prompting on disclaimer changes
final hasCurrentVersionAcknowledgedProvider = Provider<bool>((ref) {
  final repository = ref.watch(wellnessDisclaimersRepositoryProvider);
  return repository.hasAcknowledgedCurrentVersion();
});

/// Provider for current acknowledgment record (Story 1.7)
/// Returns null if no acknowledgment exists
final disclaimerAcknowledgmentProvider =
    Provider<DisclaimerAcknowledgment?>((ref) {
  final repository = ref.watch(wellnessDisclaimersRepositoryProvider);
  return repository.getDisclaimerAcknowledgment();
});

/// FutureProvider to acknowledge disclaimers (Story 1.7)
/// Per AC #3: Saves acknowledgment with timestamp
final acknowledgeDisclaimersProvider =
    FutureProvider<DisclaimerAcknowledgment>((ref) async {
  final repository = ref.read(wellnessDisclaimersRepositoryProvider);
  final acknowledgment = DisclaimerAcknowledgment.now();
  await repository.saveDisclaimerAcknowledgment(acknowledgment);

  // Invalidate dependent providers to reflect new state
  ref
    ..invalidate(hasDisclaimersAcknowledgedProvider)
    ..invalidate(hasCurrentVersionAcknowledgedProvider)
    ..invalidate(disclaimerAcknowledgmentProvider);

  return acknowledgment;
});

// ============================================================
// Crisis Hotlines Providers (Story 1.7, Task 2)
// Per AC #4: Crisis hotline numbers visible (1 tap away)
// ============================================================

/// Provider for CrisisHotlinesService (Story 1.7)
final crisisHotlinesServiceProvider = Provider<CrisisHotlinesService>((ref) {
  return CrisisHotlinesService();
});

/// Provider returning list of crisis hotlines (Story 1.7)
/// Per AC #4: Always accessible for immediate action
final crisisHotlinesProvider = Provider<List<CrisisHotline>>((ref) {
  final service = ref.watch(crisisHotlinesServiceProvider);
  return service.getCrisisHotlines();
});
