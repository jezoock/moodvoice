import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/guided_check_in_repository.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/guided_check_in_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GuidedCheckInProviders', () {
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

    group('guidedCheckInRepositoryProvider', () {
      test('creates repository instance', () {
        final repository = container.read(guidedCheckInRepositoryProvider);
        expect(repository, isA<GuidedCheckInRepository>());
      });
    });

    group('hasCompletedFirstCheckInProvider', () {
      test('returns false initially', () {
        final result = container.read(hasCompletedFirstCheckInProvider);
        expect(result, isFalse);
      });

      test('returns true after saving check-in result', () async {
        final repository = container.read(guidedCheckInRepositoryProvider);
        await repository.saveFirstCheckInResult(
          CheckInResult.now(
            readinessScore: 7,
            emotionDetected: 'calm',
            processingType: 'edge',
            durationMs: 15000,
            coachResponse: 'Test',
          ),
        );
        container.invalidate(hasCompletedFirstCheckInProvider);

        final result = container.read(hasCompletedFirstCheckInProvider);
        expect(result, isTrue);
      });
    });

    group('isOnboardingFullyCompleteProvider', () {
      test('returns false initially', () {
        final result = container.read(isOnboardingFullyCompleteProvider);
        expect(result, isFalse);
      });

      test('returns true after marking complete', () async {
        final repository = container.read(guidedCheckInRepositoryProvider);
        await repository.markOnboardingComplete();
        container.invalidate(isOnboardingFullyCompleteProvider);

        final result = container.read(isOnboardingFullyCompleteProvider);
        expect(result, isTrue);
      });
    });

    group('firstCheckInResultProvider', () {
      test('returns null initially', () {
        final result = container.read(firstCheckInResultProvider);
        expect(result, isNull);
      });

      test('returns result after saving', () async {
        final repository = container.read(guidedCheckInRepositoryProvider);
        final checkInResult = CheckInResult.now(
          readinessScore: 8,
          emotionDetected: 'happy',
          processingType: 'edge',
          durationMs: 12000,
          coachResponse: 'Feeling good.',
        );
        await repository.saveFirstCheckInResult(checkInResult);
        container.invalidate(firstCheckInResultProvider);

        final result = container.read(firstCheckInResultProvider);
        expect(result, isNotNull);
        expect(result!.readinessScore, equals(8));
      });
    });
  });
}
