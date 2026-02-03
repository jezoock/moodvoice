import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for SharedPreferences (Story 1.3, Task 6.3)
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

/// Provider for OnboardingRepository (Story 1.3, Task 6.2)
final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  throw UnimplementedError(
    'onboardingRepositoryProvider must be overridden with a valid OnboardingRepository',
  );
});

/// Async provider for OnboardingRepository that waits for SharedPreferences
final asyncOnboardingRepositoryProvider =
    FutureProvider<OnboardingRepository>((ref) async {
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  return OnboardingRepository(prefs);
});

/// Provider to check if welcome flow is complete (Story 1.3, Task 6.2)
/// Used by routing to determine redirect
final isWelcomeFlowCompleteProvider = Provider<bool>((ref) {
  final repository = ref.watch(onboardingRepositoryProvider);
  return repository.isWelcomeFlowComplete;
});

/// Async provider to check welcome flow completion status
final asyncIsWelcomeFlowCompleteProvider = FutureProvider<bool>((ref) async {
  final repository = await ref.watch(asyncOnboardingRepositoryProvider.future);
  return repository.isWelcomeFlowComplete;
});

/// Provider to mark welcome flow as complete (Story 1.3, Task 6.3)
/// Called when user reaches the consent screen (Story 1.4)
final markWelcomeFlowCompleteProvider = FutureProvider<void>((ref) async {
  final repository = ref.watch(onboardingRepositoryProvider);
  await repository.markWelcomeFlowComplete();
});

/// Provider to reset onboarding progress (for testing or re-onboarding)
final resetOnboardingProvider = FutureProvider<void>((ref) async {
  final repository = ref.watch(onboardingRepositoryProvider);
  await repository.resetProgress();
});
