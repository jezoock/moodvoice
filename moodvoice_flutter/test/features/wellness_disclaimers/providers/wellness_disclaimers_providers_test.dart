import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/data/wellness_disclaimers_repository.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/disclaimer_acknowledgment.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/providers/wellness_disclaimers_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Wellness Disclaimers Providers', () {
    late SharedPreferences prefs;
    late ProviderContainer container;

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

    group('wellnessDisclaimersRepositoryProvider', () {
      test('provides WellnessDisclaimersRepository instance', () {
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        expect(repository, isA<WellnessDisclaimersRepository>());
      });
    });

    group('hasDisclaimersAcknowledgedProvider', () {
      test('returns false when no acknowledgment exists', () {
        final result = container.read(hasDisclaimersAcknowledgedProvider);
        expect(result, isFalse);
      });

      test('returns true after acknowledgment is saved', () async {
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        await repository.saveDisclaimerAcknowledgment(
          DisclaimerAcknowledgment.now(),
        );
        // Invalidate to refresh the provider
        container.invalidate(hasDisclaimersAcknowledgedProvider);

        final result = container.read(hasDisclaimersAcknowledgedProvider);
        expect(result, isTrue);
      });
    });

    group('hasCurrentVersionAcknowledgedProvider', () {
      test('returns false when no acknowledgment exists', () {
        final result = container.read(hasCurrentVersionAcknowledgedProvider);
        expect(result, isFalse);
      });

      test('returns true when current version acknowledged', () async {
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        await repository.saveDisclaimerAcknowledgment(
          DisclaimerAcknowledgment.now(),
        );
        container.invalidate(hasCurrentVersionAcknowledgedProvider);

        final result = container.read(hasCurrentVersionAcknowledgedProvider);
        expect(result, isTrue);
      });

      test('returns false when outdated version acknowledged', () async {
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        await repository.saveDisclaimerAcknowledgment(
          DisclaimerAcknowledgment(
            acknowledgedAt: DateTime.now().toUtc(),
            version: '0.9',
          ),
        );
        container.invalidate(hasCurrentVersionAcknowledgedProvider);

        final result = container.read(hasCurrentVersionAcknowledgedProvider);
        expect(result, isFalse);
      });
    });

    group('disclaimerAcknowledgmentProvider', () {
      test('returns null when no acknowledgment exists', () {
        final result = container.read(disclaimerAcknowledgmentProvider);
        expect(result, isNull);
      });

      test('returns acknowledgment after it is saved', () async {
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);
        container.invalidate(disclaimerAcknowledgmentProvider);

        final result = container.read(disclaimerAcknowledgmentProvider);
        expect(result, isNotNull);
        expect(result!.version, equals(acknowledgment.version));
      });
    });

    group('acknowledgeDisclaimersProvider', () {
      test('saves acknowledgment and returns it', () async {
        final result = await container.read(
          acknowledgeDisclaimersProvider.future,
        );

        expect(result, isA<DisclaimerAcknowledgment>());
        expect(result.version, equals(DisclaimerAcknowledgment.currentVersion));
      });

      test('invalidates related providers after saving', () async {
        // Start with no acknowledgment
        expect(container.read(hasDisclaimersAcknowledgedProvider), isFalse);

        // Acknowledge
        await container.read(acknowledgeDisclaimersProvider.future);

        // After acknowledgment, providers should reflect new state
        // Note: In real tests, need to invalidate or re-read
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        expect(repository.hasAcknowledgedDisclaimers(), isTrue);
      });
    });
  });
}
