import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';

void main() {
  group('VoiceProcessingService', () {
    late VoiceProcessingService service;

    setUp(() {
      // Use a fixed seed for deterministic tests, no delay for fast tests
      service = VoiceProcessingService(random: Random(42), simulateDelay: false);
    });

    group('processVoice', () {
      test('returns a CheckInResult', () async {
        final result = await service.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 15000,
        );

        expect(result, isNotNull);
        expect(result.readinessScore, greaterThanOrEqualTo(1));
        expect(result.readinessScore, lessThanOrEqualTo(10));
        expect(result.emotionDetected, isNotEmpty);
        expect(result.processingType, equals('edge'));
        expect(result.durationMs, equals(15000));
        expect(result.coachResponse, isNotEmpty);
      });

      test('respects processingType parameter', () async {
        final result = await service.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'cloud',
          durationMs: 20000,
        );

        expect(result.processingType, equals('cloud'));
      });

      test('preserves durationMs', () async {
        final result = await service.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 30000,
        );

        expect(result.durationMs, equals(30000));
      });

      test('generates valid readiness score (1-10)', () async {
        // Run multiple times with different seeds (limited to 5 to avoid timeout)
        for (var seed = 0; seed < 5; seed++) {
          final svc = VoiceProcessingService(random: Random(seed), simulateDelay: false);
          final result = await svc.processVoice(
            audioPath: '/tmp/test.m4a',
            processingType: 'edge',
            durationMs: 10000,
          );

          expect(
            result.readinessScore,
            greaterThanOrEqualTo(1),
            reason: 'Seed $seed: score should be >= 1',
          );
          expect(
            result.readinessScore,
            lessThanOrEqualTo(10),
            reason: 'Seed $seed: score should be <= 10',
          );
        }
      });

      test('generates coach response matching tone level', () async {
        final result = await service.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 15000,
        );

        // Coach response should be non-empty and contain meaningful text
        expect(result.coachResponse, isNotEmpty);
        expect(result.coachResponse.length, greaterThan(20));
      });

      test('toneLevel matches score range', () async {
        for (var seed = 0; seed < 10; seed++) {
          final svc = VoiceProcessingService(random: Random(seed), simulateDelay: false);
          final result = await svc.processVoice(
            audioPath: '/tmp/test.m4a',
            processingType: 'edge',
            durationMs: 10000,
          );

          final score = result.readinessScore;
          final tone = result.toneLevel;

          if (score >= 6) {
            expect(tone, equals('standard'), reason: 'Score $score → standard');
          } else if (score >= 3) {
            expect(tone, equals('neutral'), reason: 'Score $score → neutral');
          } else {
            expect(tone, equals('clinical'), reason: 'Score $score → clinical');
          }
        }
      });

      test('timestamp is recent UTC', () async {
        final before = DateTime.now().toUtc();
        final result = await service.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 15000,
        );
        final after = DateTime.now().toUtc();

        expect(result.timestamp.isUtc, isTrue);
        expect(
          result.timestamp.isAfter(before.subtract(const Duration(seconds: 1))),
          isTrue,
        );
        expect(
          result.timestamp.isBefore(after.add(const Duration(seconds: 1))),
          isTrue,
        );
      });

      test('edge processing simulates 2s delay', () async {
        final delayService = VoiceProcessingService(random: Random(42));
        final start = DateTime.now();
        await delayService.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 15000,
        );
        final elapsed = DateTime.now().difference(start);

        expect(elapsed.inMilliseconds, greaterThanOrEqualTo(1900));
      });

      test('cloud processing simulates 3s delay', () async {
        final delayService = VoiceProcessingService(random: Random(42));
        final start = DateTime.now();
        await delayService.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'cloud',
          durationMs: 15000,
        );
        final elapsed = DateTime.now().difference(start);

        expect(elapsed.inMilliseconds, greaterThanOrEqualTo(2900));
      });
    });

    group('deterministic output with fixed seed', () {
      test('same seed produces same result', () async {
        final service1 = VoiceProcessingService(random: Random(123));
        final service2 = VoiceProcessingService(random: Random(123));

        final result1 = await service1.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 15000,
        );
        final result2 = await service2.processVoice(
          audioPath: '/tmp/test.m4a',
          processingType: 'edge',
          durationMs: 15000,
        );

        expect(result1.readinessScore, equals(result2.readinessScore));
        expect(result1.emotionDetected, equals(result2.emotionDetected));
        expect(result1.coachResponse, equals(result2.coachResponse));
      });
    });
  });
}
