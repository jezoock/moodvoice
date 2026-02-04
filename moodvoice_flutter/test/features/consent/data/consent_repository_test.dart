import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/data/consent_repository.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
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
  });
}
