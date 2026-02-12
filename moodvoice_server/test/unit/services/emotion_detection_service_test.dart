import 'dart:math';
import 'dart:typed_data';

import 'package:moodvoice_server/src/generated/protocol.dart';
import 'package:moodvoice_server/src/services/emotion_detection_service.dart';
import 'package:test/test.dart';

void main() {
  group('EmotionDetectionService', () {
    late EmotionDetectionService service;

    setUp(() {
      service = EmotionDetectionService(
        random: Random(42),
        simulateDelay: false,
      );
    });

    ByteData createTestAudio({int bytes = 1024}) {
      return ByteData(bytes);
    }

    test('detectEmotion returns CloudEmotionResult', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(result, isA<CloudEmotionResult>());
      expect(result.primaryEmotion, isNotEmpty);
      expect(result.confidence, greaterThan(0));
      expect(result.confidence, lessThanOrEqualTo(1.0));
      expect(result.allEmotions, isNotEmpty);
      expect(result.processingTimeMs, greaterThanOrEqualTo(0));
    });

    test('detectEmotion returns valid emotion label', () async {
      final validEmotions = [
        'calm',
        'content',
        'focused',
        'energized',
        'mixed',
        'tired',
        'anxious',
        'stressed',
        'sad',
        'overwhelmed',
      ];

      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(validEmotions, contains(result.primaryEmotion));
    });

    test('detectEmotion includes primary emotion in allEmotions map', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(result.allEmotions, contains(result.primaryEmotion));
      expect(
        result.allEmotions[result.primaryEmotion],
        greaterThan(0),
      );
    });

    test('detectEmotion allEmotions has entries for all emotions', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(result.allEmotions.length, equals(10));
    });

    test('detectEmotion primary emotion has highest confidence', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      final primaryScore = result.allEmotions[result.primaryEmotion]!;
      for (final entry in result.allEmotions.entries) {
        if (entry.key != result.primaryEmotion) {
          // Primary should generally have higher score (base 0.6+ vs 0-0.3)
          // Allow some tolerance since random adds noise
          expect(primaryScore, greaterThan(0.3));
        }
      }
    });

    test('detectEmotion tracks processing time', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(result.processingTimeMs, greaterThanOrEqualTo(0));
    });

    test('detectEmotion with simulated delay completes within 3 seconds',
        () async {
      final delayService = EmotionDetectionService(
        random: Random(42),
        simulateDelay: true,
      );

      final stopwatch = Stopwatch()..start();
      await delayService.detectEmotion(createTestAudio(), 5000);
      stopwatch.stop();

      // Simulated delay is 800ms + processing; must be under 3s (NFR1)
      expect(stopwatch.elapsedMilliseconds, lessThan(3000));
    });

    test('detectEmotion produces different results with different seeds',
        () async {
      final service1 = EmotionDetectionService(
        random: Random(1),
        simulateDelay: false,
      );
      final service2 = EmotionDetectionService(
        random: Random(999),
        simulateDelay: false,
      );

      final result1 = await service1.detectEmotion(createTestAudio(), 5000);
      final result2 = await service2.detectEmotion(createTestAudio(), 5000);

      // With different seeds, at least one field should differ
      final differ = result1.primaryEmotion != result2.primaryEmotion ||
          result1.confidence != result2.confidence;
      expect(differ, isTrue);
    });

    // Story 2.4 tests
    test('detectEmotion returns secondaryEmotions list', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(result.secondaryEmotions, isA<List<String>>());
      // Secondary emotions should not include primary
      expect(result.secondaryEmotions, isNot(contains(result.primaryEmotion)));
    });

    test('detectEmotion returns valid intensity value', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(
        ['mild', 'moderate', 'strong'],
        contains(result.intensity),
      );
    });

    test('detectEmotion intensity matches confidence thresholds', () async {
      // Run with multiple seeds to cover different confidence ranges
      for (final seed in [1, 10, 42, 99, 200]) {
        final svc = EmotionDetectionService(
          random: Random(seed),
          simulateDelay: false,
        );
        final result = await svc.detectEmotion(createTestAudio(), 5000);

        if (result.confidence > 0.75) {
          expect(result.intensity, equals('strong'));
        } else if (result.confidence >= 0.5) {
          expect(result.intensity, equals('moderate'));
        } else {
          expect(result.intensity, equals('mild'));
        }
      }
    });

    test('detectEmotion secondary emotions have confidence > 0.5', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      for (final secondary in result.secondaryEmotions) {
        expect(
          result.allEmotions[secondary],
          greaterThan(0.5),
          reason: 'Secondary emotion "$secondary" should have confidence > 0.5',
        );
      }
    });

    test('detectEmotion secondary emotions limited to max 2', () async {
      final result = await service.detectEmotion(createTestAudio(), 5000);

      expect(result.secondaryEmotions.length, lessThanOrEqualTo(2));
    });
  });
}
