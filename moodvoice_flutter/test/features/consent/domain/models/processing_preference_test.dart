import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

void main() {
  group('ProcessingPreference', () {
    test('has exactly two values', () {
      expect(ProcessingPreference.values.length, equals(2));
    });

    test('values are edge and cloud', () {
      expect(ProcessingPreference.values, contains(ProcessingPreference.edge));
      expect(ProcessingPreference.values, contains(ProcessingPreference.cloud));
    });

    test('edge is first value', () {
      expect(ProcessingPreference.values[0], equals(ProcessingPreference.edge));
    });

    test('cloud is second value', () {
      expect(
        ProcessingPreference.values[1],
        equals(ProcessingPreference.cloud),
      );
    });
  });

  group('ProcessingPreferenceExtension', () {
    group('displayName', () {
      test('edge returns On-Device Processing', () {
        expect(
          ProcessingPreference.edge.displayName,
          equals('On-Device Processing'),
        );
      });

      test('cloud returns Cloud Processing', () {
        expect(
          ProcessingPreference.cloud.displayName,
          equals('Cloud Processing'),
        );
      });
    });

    group('description', () {
      test('edge describes privacy benefits', () {
        final description = ProcessingPreference.edge.description;
        expect(description, contains('never leaves'));
        expect(description, contains('device'));
      });

      test('cloud describes accuracy benefits', () {
        final description = ProcessingPreference.cloud.description;
        expect(description, contains('accurate'));
      });
    });

    group('trustSignal', () {
      test('edge has zero transmission signal', () {
        expect(
          ProcessingPreference.edge.trustSignal,
          equals('Zero data transmission'),
        );
      });

      test('cloud has encrypted + auto-deleted signal', () {
        expect(
          ProcessingPreference.cloud.trustSignal,
          equals('Encrypted + auto-deleted'),
        );
      });
    });

    group('benefits', () {
      test('edge has at least 3 benefits', () {
        expect(
          ProcessingPreference.edge.benefits.length,
          greaterThanOrEqualTo(3),
        );
      });

      test('cloud has at least 3 benefits', () {
        expect(
          ProcessingPreference.cloud.benefits.length,
          greaterThanOrEqualTo(3),
        );
      });

      test('edge benefits include privacy', () {
        final benefits = ProcessingPreference.edge.benefits.join(' ');
        expect(benefits.toLowerCase(), contains('privacy'));
      });

      test('cloud benefits include accurate', () {
        final benefits = ProcessingPreference.cloud.benefits.join(' ');
        expect(benefits.toLowerCase(), contains('accurate'));
      });
    });

    group('toJson and fromJson', () {
      test('edge serializes to edge string', () {
        expect(ProcessingPreference.edge.toJson(), equals('edge'));
      });

      test('cloud serializes to cloud string', () {
        expect(ProcessingPreference.cloud.toJson(), equals('cloud'));
      });

      test('edge deserializes from edge string', () {
        expect(
          ProcessingPreferenceExtension.fromJson('edge'),
          equals(ProcessingPreference.edge),
        );
      });

      test('cloud deserializes from cloud string', () {
        expect(
          ProcessingPreferenceExtension.fromJson('cloud'),
          equals(ProcessingPreference.cloud),
        );
      });

      test('invalid string throws ArgumentError', () {
        expect(
          () => ProcessingPreferenceExtension.fromJson('invalid'),
          throwsArgumentError,
        );
      });

      test('round-trip edge preserves value', () {
        const original = ProcessingPreference.edge;
        final json = original.toJson();
        final restored = ProcessingPreferenceExtension.fromJson(json);
        expect(restored, equals(original));
      });

      test('round-trip cloud preserves value', () {
        const original = ProcessingPreference.cloud;
        final json = original.toJson();
        final restored = ProcessingPreferenceExtension.fromJson(json);
        expect(restored, equals(original));
      });
    });
  });
}
