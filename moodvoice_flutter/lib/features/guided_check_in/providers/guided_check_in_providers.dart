import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/guided_check_in_repository.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Repository provider for guided check-in persistence (Story 1.8)
final guidedCheckInRepositoryProvider =
    Provider<GuidedCheckInRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return GuidedCheckInRepository(prefs);
});

/// Boolean provider for navigation guard (Story 1.8, Task 8)
/// Returns true if user has completed their first check-in
final hasCompletedFirstCheckInProvider = Provider<bool>((ref) {
  final repository = ref.watch(guidedCheckInRepositoryProvider);
  return repository.hasCompletedFirstCheckIn();
});

/// Boolean provider for full onboarding completion (Story 1.8)
final isOnboardingFullyCompleteProvider = Provider<bool>((ref) {
  final repository = ref.watch(guidedCheckInRepositoryProvider);
  return repository.isOnboardingComplete();
});

/// Provider for the first check-in result (Story 1.8)
final firstCheckInResultProvider = Provider<CheckInResult?>((ref) {
  final repository = ref.watch(guidedCheckInRepositoryProvider);
  return repository.getFirstCheckInResult();
});
