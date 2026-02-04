import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/data/consent_repository.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_notifier.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ConsentProviders', () {
    late ProviderContainer container;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();

      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    group('consentStateProvider', () {
      test('provides ConsentNotifier instance', () {
        final notifier = container.read(consentStateProvider.notifier);
        expect(notifier, isA<ConsentNotifier>());
      });

      test('state is accessible through provider', () {
        final state = container.read(consentStateProvider);
        expect(state.selectedPreference, isNull);
        expect(state.isCheckboxChecked, isFalse);
      });

      test('notifier methods update state', () {
        final notifier = container.read(consentStateProvider.notifier);
        notifier.selectEdge();

        final state = container.read(consentStateProvider);
        expect(state.selectedPreference, ProcessingPreference.edge);
      });
    });

    group('consentRepositoryProvider', () {
      test('provides ConsentRepository instance', () {
        final repository = container.read(consentRepositoryProvider);
        expect(repository, isA<ConsentRepository>());
      });
    });

    group('hasValidConsentProvider', () {
      test('returns false when no consent stored', () async {
        final hasConsent = container.read(hasValidConsentProvider);
        expect(hasConsent, isFalse);
      });

      test('returns true when consent is stored', () async {
        final repository = container.read(consentRepositoryProvider);
        await repository.saveConsent(
          ConsentRecord.now(preference: ProcessingPreference.edge),
        );

        // Refresh the provider to pick up the new value
        container.invalidate(hasValidConsentProvider);
        final hasConsent = container.read(hasValidConsentProvider);
        expect(hasConsent, isTrue);
      });
    });

    group('processingPreferenceProvider', () {
      test('returns null when no consent stored', () async {
        final result = await container.read(processingPreferenceProvider.future);
        expect(result, isNull);
      });

      test('returns edge preference when edge consent stored', () async {
        final repository = container.read(consentRepositoryProvider);
        await repository.saveConsent(
          ConsentRecord.now(preference: ProcessingPreference.edge),
        );

        container.invalidate(processingPreferenceProvider);
        final result = await container.read(processingPreferenceProvider.future);
        expect(result, ProcessingPreference.edge);
      });

      test('returns cloud preference when cloud consent stored', () async {
        final repository = container.read(consentRepositoryProvider);
        await repository.saveConsent(
          ConsentRecord.now(preference: ProcessingPreference.cloud),
        );

        container.invalidate(processingPreferenceProvider);
        final result = await container.read(processingPreferenceProvider.future);
        expect(result, ProcessingPreference.cloud);
      });
    });

    group('grantConsentProvider', () {
      test('saves consent and returns record', () async {
        final result = await container.read(
          grantConsentProvider(ProcessingPreference.edge).future,
        );

        expect(result, isA<ConsentRecord>());
        expect(result.preference, ProcessingPreference.edge);
      });

      test('consent is persisted after grant', () async {
        await container.read(
          grantConsentProvider(ProcessingPreference.cloud).future,
        );

        container.invalidate(hasValidConsentProvider);
        final hasConsent = container.read(hasValidConsentProvider);
        expect(hasConsent, isTrue);
      });

      test('sets correct timestamp', () async {
        final before = DateTime.now().toUtc();

        final result = await container.read(
          grantConsentProvider(ProcessingPreference.edge).future,
        );

        final after = DateTime.now().toUtc();

        expect(result.grantedAt.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);
        expect(result.grantedAt.isBefore(after.add(const Duration(seconds: 1))), isTrue);
      });
    });
  });
}
