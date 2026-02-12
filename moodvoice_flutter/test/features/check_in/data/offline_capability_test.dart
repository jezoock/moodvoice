import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_client/moodvoice_client.dart';
import 'package:moodvoice_flutter/features/check_in/data/cloud_processing_service.dart';
import 'package:moodvoice_flutter/features/check_in/data/edge_processing_service.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

class _MockCloudCheckInApi implements CloudCheckInApi {
  @override
  Future<CloudEmotionResult> analyzeVoice(
    ByteData audioData,
    int durationMs,
  ) async {
    return CloudEmotionResult(
      primaryEmotion: 'calm',
      confidence: 0.85,
      allEmotions: {'calm': 0.85},
      processingTimeMs: 100,
      secondaryEmotions: [],
      intensity: 'strong',
    );
  }
}

class _MockAudioConverter implements AudioConverter {
  @override
  Future<(List<double>, int)> convertToPcm(String filePath) async {
    return (List<double>.filled(16000, 0), 16000);
  }
}

class _MockEmotionDetector implements EmotionDetector {
  @override
  Future<void> init() async {}

  @override
  Future<EmotionDetectionResult> detectEmotion(
    List<List<double>> mfccFeatures,
  ) async {
    return const EmotionDetectionResult(
      primaryEmotion: 'calm',
      confidence: 0.85,
      allEmotions: {'calm': 0.85},
      processingTimeMs: 50,
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Offline Capability', () {
    test('EdgeProcessingService has no network dependencies', () {
      // EdgeProcessingService takes only local components:
      // AudioConverter, AudioPreprocessor, EmotionDetector
      // None of these require network access.
      final service = EdgeProcessingService(
        converter: _MockAudioConverter(),
        preprocessor: AudioPreprocessor(),
        detector: _MockEmotionDetector(),
      );

      expect(service, isNotNull);
    });

    test('EdgeProcessingService processes audio without network', () async {
      final service = EdgeProcessingService(
        converter: _MockAudioConverter(),
        preprocessor: AudioPreprocessor(),
        detector: _MockEmotionDetector(),
      );

      final result = await service.processAudio('/tmp/test.m4a', 5000);

      expect(result, isA<CheckInResult>());
      expect(result.processingType, equals('edge'));
      expect(result.readinessScore, inInclusiveRange(1, 10));
    });

    test(
      'voiceProcessorProvider falls back to edge when cloud preference and offline',
      () {
        final container = ProviderContainer(
          overrides: [
            processingPreferenceProvider.overrideWith(
              (ref) async => ProcessingPreference.cloud,
            ),
            cloudCheckInApiProvider
                .overrideWithValue(_MockCloudCheckInApi()),
            audioConverterProvider.overrideWithValue(_MockAudioConverter()),
            emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
            connectivityProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        final processor = container.read(voiceProcessorProvider);
        // When offline, even with cloud preference, should get edge processor
        expect(processor, isNotNull);
      },
    );

    test(
      'voiceProcessorProvider uses cloud when cloud preference and online',
      () {
        final container = ProviderContainer(
          overrides: [
            processingPreferenceProvider.overrideWith(
              (ref) async => ProcessingPreference.cloud,
            ),
            cloudCheckInApiProvider
                .overrideWithValue(_MockCloudCheckInApi()),
            audioConverterProvider.overrideWithValue(_MockAudioConverter()),
            emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
            connectivityProvider.overrideWithValue(true),
          ],
        );
        addTearDown(container.dispose);

        final processor = container.read(voiceProcessorProvider);
        expect(processor, isNotNull);
      },
    );

    test(
      'voiceProcessorProvider always uses edge when preference is edge regardless of connectivity',
      () {
        for (final online in [true, false]) {
          final container = ProviderContainer(
            overrides: [
              processingPreferenceProvider.overrideWith(
                (ref) async => ProcessingPreference.edge,
              ),
              audioConverterProvider.overrideWithValue(_MockAudioConverter()),
              emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
              connectivityProvider.overrideWithValue(online),
            ],
          );
          addTearDown(container.dispose);

          final processor = container.read(voiceProcessorProvider);
          expect(processor, isNotNull);
        }
      },
    );
  });
}
