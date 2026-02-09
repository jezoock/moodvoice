import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/data/wellness_disclaimers_repository.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/disclaimer_acknowledgment.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WellnessDisclaimersRepository', () {
    late SharedPreferences prefs;
    late WellnessDisclaimersRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repository = WellnessDisclaimersRepository(prefs);
    });

    group('hasAcknowledgedDisclaimers', () {
      test('returns false when no acknowledgment exists', () {
        expect(repository.hasAcknowledgedDisclaimers(), isFalse);
      });

      test('returns true after acknowledgment is saved', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);

        expect(repository.hasAcknowledgedDisclaimers(), isTrue);
      });

      test('returns false after acknowledgment is cleared', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);
        await repository.clearAcknowledgment();

        expect(repository.hasAcknowledgedDisclaimers(), isFalse);
      });
    });

    group('hasAcknowledgedCurrentVersion', () {
      test('returns false when no acknowledgment exists', () {
        expect(repository.hasAcknowledgedCurrentVersion(), isFalse);
      });

      test('returns true when current version is acknowledged', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);

        expect(repository.hasAcknowledgedCurrentVersion(), isTrue);
      });

      test('returns false when outdated version is acknowledged', () async {
        final oldAcknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: DateTime.now().toUtc(),
          version: '0.9', // outdated version
        );
        await repository.saveDisclaimerAcknowledgment(oldAcknowledgment);

        expect(repository.hasAcknowledgedCurrentVersion(), isFalse);
      });
    });

    group('saveDisclaimerAcknowledgment', () {
      test('saves acknowledgment to preferences', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);

        final retrieved = repository.getDisclaimerAcknowledgment();
        expect(retrieved, isNotNull);
        expect(retrieved!.version, equals(acknowledgment.version));
      });

      test('saves boolean flag for quick check', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);

        expect(prefs.getBool('disclaimers_acknowledged'), isTrue);
      });

      test('saves current version string', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);

        expect(
          prefs.getString('disclaimers_version'),
          equals(DisclaimerAcknowledgment.currentVersion),
        );
      });
    });

    group('getDisclaimerAcknowledgment', () {
      test('returns null when no acknowledgment exists', () {
        expect(repository.getDisclaimerAcknowledgment(), isNull);
      });

      test('returns saved acknowledgment', () async {
        final acknowledgment = DisclaimerAcknowledgment(
          acknowledgedAt: DateTime.utc(2026, 2, 5, 10, 30),
        );
        await repository.saveDisclaimerAcknowledgment(acknowledgment);

        final retrieved = repository.getDisclaimerAcknowledgment();
        expect(retrieved, equals(acknowledgment));
      });

      test('returns null when data is corrupted', () async {
        // Manually corrupt the data
        await prefs.setString('disclaimers_record', 'not-valid-json');
        await prefs.setBool('disclaimers_acknowledged', true);

        expect(repository.getDisclaimerAcknowledgment(), isNull);
      });
    });

    group('clearAcknowledgment', () {
      test('removes acknowledgment record', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);
        await repository.clearAcknowledgment();

        expect(repository.getDisclaimerAcknowledgment(), isNull);
      });

      test('sets boolean flag to false', () async {
        final acknowledgment = DisclaimerAcknowledgment.now();
        await repository.saveDisclaimerAcknowledgment(acknowledgment);
        await repository.clearAcknowledgment();

        expect(prefs.getBool('disclaimers_acknowledged'), isFalse);
      });
    });
  });
}
