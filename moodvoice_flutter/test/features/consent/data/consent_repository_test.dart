import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/data/consent_repository.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/research_consent_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ConsentRepository', () {
    late ConsentRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      repository = ConsentRepository(prefs);
    });

    group('hasValidConsent', () {
      test('returns false when no consent exists', () {
        expect(repository.hasValidConsent, isFalse);
      });

      test('returns true after consent is saved', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        expect(repository.hasValidConsent, isTrue);
      });

      test('returns true for edge preference', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        expect(repository.hasValidConsent, isTrue);
      });

      test('returns true for cloud preference', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.cloud);
        await repository.saveConsent(record);

        expect(repository.hasValidConsent, isTrue);
      });
    });

    group('saveConsent', () {
      test('saves edge preference', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.preference, equals(ProcessingPreference.edge));
      });

      test('saves cloud preference', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.cloud);
        await repository.saveConsent(record);

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.preference, equals(ProcessingPreference.cloud));
      });

      test('saves timestamp', () async {
        final before = DateTime.now().toUtc();
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);
        final after = DateTime.now().toUtc();

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(
          retrieved!.grantedAt.isAfter(before) ||
          retrieved.grantedAt.isAtSameMomentAs(before),
          isTrue,
        );
        expect(
          retrieved.grantedAt.isBefore(after) ||
          retrieved.grantedAt.isAtSameMomentAs(after),
          isTrue,
        );
      });

      test('saves version', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.version, equals(ConsentRecord.currentVersion));
      });

      test('overwrites previous consent', () async {
        final edgeRecord = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(edgeRecord);

        final cloudRecord = ConsentRecord.now(preference: ProcessingPreference.cloud);
        await repository.saveConsent(cloudRecord);

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.preference, equals(ProcessingPreference.cloud));
      });
    });

    group('getConsent', () {
      test('returns null when no consent exists', () {
        final result = repository.getConsent();
        expect(result, isNull);
      });

      test('returns saved consent', () async {
        final record = ConsentRecord(
          preference: ProcessingPreference.edge,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 30),
        );
        await repository.saveConsent(record);

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.preference, equals(ProcessingPreference.edge));
      });

      test('preserves grantedAt timestamp', () async {
        final timestamp = DateTime.utc(2026, 2, 3, 10, 15, 30);
        final record = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: timestamp,
        );
        await repository.saveConsent(record);

        final retrieved = repository.getConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.grantedAt, equals(timestamp));
      });
    });

    group('getProcessingPreference', () {
      test('returns null when no consent exists', () {
        final result = repository.getProcessingPreference();
        expect(result, isNull);
      });

      test('returns edge when edge consent saved', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        expect(repository.getProcessingPreference(), equals(ProcessingPreference.edge));
      });

      test('returns cloud when cloud consent saved', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.cloud);
        await repository.saveConsent(record);

        expect(repository.getProcessingPreference(), equals(ProcessingPreference.cloud));
      });
    });

    group('revokeConsent', () {
      test('removes consent', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);
        expect(repository.hasValidConsent, isTrue);

        await repository.revokeConsent();

        expect(repository.hasValidConsent, isFalse);
      });

      test('getConsent returns null after revoke', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        await repository.revokeConsent();

        expect(repository.getConsent(), isNull);
      });

      test('can re-consent after revoke', () async {
        final edgeRecord = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(edgeRecord);
        await repository.revokeConsent();

        final cloudRecord = ConsentRecord.now(preference: ProcessingPreference.cloud);
        await repository.saveConsent(cloudRecord);

        expect(repository.hasValidConsent, isTrue);
        expect(repository.getProcessingPreference(), equals(ProcessingPreference.cloud));
      });
    });

    group('persistence', () {
      test('consent persists across repository instances', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);

        // Create new repository instance with same SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        final newRepository = ConsentRepository(prefs);

        expect(newRepository.hasValidConsent, isTrue);
        expect(newRepository.getProcessingPreference(), equals(ProcessingPreference.edge));
      });

      test('revocation persists across repository instances', () async {
        final record = ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(record);
        await repository.revokeConsent();

        final prefs = await SharedPreferences.getInstance();
        final newRepository = ConsentRepository(prefs);

        expect(newRepository.hasValidConsent, isFalse);
      });
    });

    // ============================================================
    // Research Consent Tests (Story 1.5)
    // ============================================================

    group('hasResearchConsent', () {
      test('returns false when no research consent exists', () {
        expect(repository.hasResearchConsent(), isFalse);
      });

      test('returns true after opt-in', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);

        expect(repository.hasResearchConsent(), isTrue);
      });

      test('returns true after opt-out (user made a choice)', () async {
        final record = ResearchConsentRecord.optOut();
        await repository.saveResearchConsent(record);

        expect(repository.hasResearchConsent(), isTrue);
      });
    });

    group('isResearchOptedIn', () {
      test('returns false when no research consent exists', () {
        expect(repository.isResearchOptedIn(), isFalse);
      });

      test('returns true when opted in', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);

        expect(repository.isResearchOptedIn(), isTrue);
      });

      test('returns false when opted out', () async {
        final record = ResearchConsentRecord.optOut();
        await repository.saveResearchConsent(record);

        expect(repository.isResearchOptedIn(), isFalse);
      });
    });

    group('saveResearchConsent', () {
      test('saves opt-in record', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.isOptedIn, isTrue);
      });

      test('saves opt-out record', () async {
        final record = ResearchConsentRecord.optOut();
        await repository.saveResearchConsent(record);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.isOptedIn, isFalse);
      });

      test('saves timestamp', () async {
        final before = DateTime.now().toUtc();
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);
        final after = DateTime.now().toUtc();

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(
          retrieved!.grantedAt.isAfter(before) ||
              retrieved.grantedAt.isAtSameMomentAs(before),
          isTrue,
        );
        expect(
          retrieved.grantedAt.isBefore(after) ||
              retrieved.grantedAt.isAtSameMomentAs(after),
          isTrue,
        );
      });

      test('saves version', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.version, equals(ResearchConsentRecord.currentVersion));
      });

      test('overwrites previous research consent', () async {
        final optInRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(optInRecord);

        final optOutRecord = ResearchConsentRecord.optOut();
        await repository.saveResearchConsent(optOutRecord);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.isOptedIn, isFalse);
      });
    });

    group('getResearchConsent', () {
      test('returns null when no research consent exists', () {
        final result = repository.getResearchConsent();
        expect(result, isNull);
      });

      test('returns saved opt-in research consent', () async {
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 30),
        );
        await repository.saveResearchConsent(record);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.isOptedIn, isTrue);
      });

      test('returns saved opt-out research consent', () async {
        final record = ResearchConsentRecord(
          isOptedIn: false,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 30),
        );
        await repository.saveResearchConsent(record);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.isOptedIn, isFalse);
      });

      test('preserves grantedAt timestamp', () async {
        final timestamp = DateTime.utc(2026, 2, 3, 10, 15, 30);
        final record = ResearchConsentRecord(
          isOptedIn: true,
          grantedAt: timestamp,
        );
        await repository.saveResearchConsent(record);

        final retrieved = repository.getResearchConsent();
        expect(retrieved, isNotNull);
        expect(retrieved!.grantedAt, equals(timestamp));
      });
    });

    group('withdrawResearchConsent', () {
      test('sets isOptedIn to false', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);
        expect(repository.isResearchOptedIn(), isTrue);

        await repository.withdrawResearchConsent();

        expect(repository.isResearchOptedIn(), isFalse);
      });

      test('maintains hasResearchConsent as true after withdrawal', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);

        await repository.withdrawResearchConsent();

        expect(repository.hasResearchConsent(), isTrue);
      });

      test('can re-opt-in after withdrawal', () async {
        final optInRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(optInRecord);
        await repository.withdrawResearchConsent();

        final newOptInRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(newOptInRecord);

        expect(repository.isResearchOptedIn(), isTrue);
      });
    });

    group('research consent persistence', () {
      test('research consent persists across repository instances', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);

        final prefs = await SharedPreferences.getInstance();
        final newRepository = ConsentRepository(prefs);

        expect(newRepository.hasResearchConsent(), isTrue);
        expect(newRepository.isResearchOptedIn(), isTrue);
      });

      test('withdrawal persists across repository instances', () async {
        final record = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(record);
        await repository.withdrawResearchConsent();

        final prefs = await SharedPreferences.getInstance();
        final newRepository = ConsentRepository(prefs);

        expect(newRepository.hasResearchConsent(), isTrue);
        expect(newRepository.isResearchOptedIn(), isFalse);
      });
    });

    group('biometric and research consent independence', () {
      test('biometric consent does not affect research consent', () async {
        final biometricRecord =
            ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(biometricRecord);

        expect(repository.hasValidConsent, isTrue);
        expect(repository.hasResearchConsent(), isFalse);
      });

      test('research consent does not affect biometric consent', () async {
        final researchRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(researchRecord);

        expect(repository.hasResearchConsent(), isTrue);
        expect(repository.hasValidConsent, isFalse);
      });

      test('both consents can be saved independently', () async {
        final biometricRecord =
            ConsentRecord.now(preference: ProcessingPreference.cloud);
        await repository.saveConsent(biometricRecord);

        final researchRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(researchRecord);

        expect(repository.hasValidConsent, isTrue);
        expect(
          repository.getProcessingPreference(),
          equals(ProcessingPreference.cloud),
        );
        expect(repository.hasResearchConsent(), isTrue);
        expect(repository.isResearchOptedIn(), isTrue);
      });

      test('revoking biometric consent does not affect research consent',
          () async {
        final biometricRecord =
            ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(biometricRecord);
        final researchRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(researchRecord);

        await repository.revokeConsent();

        expect(repository.hasValidConsent, isFalse);
        expect(repository.hasResearchConsent(), isTrue);
        expect(repository.isResearchOptedIn(), isTrue);
      });

      test('withdrawing research consent does not affect biometric consent',
          () async {
        final biometricRecord =
            ConsentRecord.now(preference: ProcessingPreference.edge);
        await repository.saveConsent(biometricRecord);
        final researchRecord = ResearchConsentRecord.optIn();
        await repository.saveResearchConsent(researchRecord);

        await repository.withdrawResearchConsent();

        expect(repository.hasValidConsent, isTrue);
        expect(
          repository.getProcessingPreference(),
          equals(ProcessingPreference.edge),
        );
        expect(repository.isResearchOptedIn(), isFalse);
      });
    });
  });
}
