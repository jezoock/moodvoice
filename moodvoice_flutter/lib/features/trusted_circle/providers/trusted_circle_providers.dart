import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/trusted_circle/data/contact_picker_service.dart';
import 'package:moodvoice_flutter/features/trusted_circle/data/trusted_circle_repository.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_circle_setup_state.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:moodvoice_flutter/features/trusted_circle/providers/trusted_circle_setup_notifier.dart';

// ============================================================
// Trusted Circle Providers (Story 1.6)
// Per FR36: Emergency contact setup
// Per NFR13: Separate encryption for contact data
// ============================================================

/// Provider for FlutterSecureStorage instance
/// Used for encrypted storage of Trusted Circle contacts
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
});

/// Provider for TrustedCircleRepository
/// Manages persistence of trusted contacts with separate encryption
final trustedCircleRepositoryProvider = Provider<TrustedCircleRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  return TrustedCircleRepository(prefs, secureStorage);
});

/// StateNotifierProvider for Trusted Circle setup UI state
/// Manages: contact list, submission state, skip/complete state
final trustedCircleSetupStateProvider =
    StateNotifierProvider<TrustedCircleSetupNotifier, TrustedCircleSetupState>(
        (ref) {
  return TrustedCircleSetupNotifier();
});

/// Provider checking if user has made a setup choice (completed or skipped)
/// Used for routing - to know if user has seen the Trusted Circle setup screen
final hasTrustedCircleSetupProvider = Provider<bool>((ref) {
  final repository = ref.watch(trustedCircleRepositoryProvider);
  return repository.hasTrustedCircleSetup();
});

/// Provider checking if user skipped setup
/// May be used for gentle reminders in settings
final isTrustedCircleSkippedProvider = Provider<bool>((ref) {
  final repository = ref.watch(trustedCircleRepositoryProvider);
  return repository.isSetupSkipped();
});

/// FutureProvider for retrieving saved trusted contacts
/// Returns empty list if none saved or decryption fails
final trustedContactsProvider = FutureProvider<List<TrustedContact>>((ref) async {
  final repository = ref.watch(trustedCircleRepositoryProvider);
  return repository.getTrustedContacts();
});

/// FutureProvider.family to save trusted contacts
/// Saves contacts and returns success/failure
final saveTrustedContactsProvider =
    FutureProvider.family<void, List<TrustedContact>>(
  (ref, contacts) async {
    final repository = ref.read(trustedCircleRepositoryProvider);
    await repository.saveTrustedContacts(contacts);
    // Invalidate dependent providers
    ref
      ..invalidate(hasTrustedCircleSetupProvider)
      ..invalidate(isTrustedCircleSkippedProvider)
      ..invalidate(trustedContactsProvider);
  },
);

/// FutureProvider to mark setup as skipped
final markSetupSkippedProvider = FutureProvider<void>((ref) async {
  final repository = ref.read(trustedCircleRepositoryProvider);
  await repository.markSetupSkipped();
  // Invalidate dependent providers
  ref
    ..invalidate(hasTrustedCircleSetupProvider)
    ..invalidate(isTrustedCircleSkippedProvider);
});

// ============================================================
// Contact Picker Providers (Story 1.6, Task 2)
// ============================================================

/// Provider for ContactPickerService
/// Handles device contact access
final contactPickerServiceProvider = Provider<ContactPickerService>((ref) {
  return ContactPickerService();
});

/// FutureProvider for contacts permission status
final contactsPermissionProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(contactPickerServiceProvider);
  return service.hasContactsPermission();
});

/// FutureProvider to request contacts permission
final requestContactsPermissionProvider = FutureProvider<bool>((ref) async {
  final service = ref.read(contactPickerServiceProvider);
  final granted = await service.requestContactsPermission();
  if (granted) {
    ref.invalidate(contactsPermissionProvider);
  }
  return granted;
});

/// FutureProvider to pick a contact from device
final pickContactProvider = FutureProvider<PickedContact?>((ref) async {
  final service = ref.read(contactPickerServiceProvider);
  return service.pickContact();
});
