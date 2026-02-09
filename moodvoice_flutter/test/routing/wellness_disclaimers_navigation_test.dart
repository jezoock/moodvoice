import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/data/wellness_disclaimers_repository.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/providers/wellness_disclaimers_providers.dart';
import 'package:moodvoice_flutter/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Wellness Disclaimers Navigation (Story 1.7)', () {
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

    group('AppRoutes', () {
      test('wellnessDisclaimers route is defined', () {
        expect(AppRoutes.wellnessDisclaimers, equals('/onboarding/disclaimers'));
      });
    });

    group('hasDisclaimersAcknowledgedProvider', () {
      test('returns false when disclaimers not acknowledged', () {
        final result = container.read(hasDisclaimersAcknowledgedProvider);
        expect(result, isFalse);
      });

      test('returns true when disclaimers are acknowledged', () async {
        final repository = container.read(wellnessDisclaimersRepositoryProvider);
        await repository.saveDisclaimerAcknowledgment(
          await container.read(acknowledgeDisclaimersProvider.future),
        );
        container.invalidate(hasDisclaimersAcknowledgedProvider);

        final result = container.read(hasDisclaimersAcknowledgedProvider);
        expect(result, isTrue);
      });
    });

    group('WellnessDisclaimersRepository guard methods', () {
      test('hasAcknowledgedDisclaimers returns false initially', () {
        final repository = WellnessDisclaimersRepository(prefs);
        expect(repository.hasAcknowledgedDisclaimers(), isFalse);
      });

      test('hasAcknowledgedCurrentVersion returns false initially', () {
        final repository = WellnessDisclaimersRepository(prefs);
        expect(repository.hasAcknowledgedCurrentVersion(), isFalse);
      });
    });
  });
}
