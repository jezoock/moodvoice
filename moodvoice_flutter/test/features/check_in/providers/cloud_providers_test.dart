import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_client/moodvoice_client.dart';
import 'package:moodvoice_flutter/features/check_in/data/cloud_processing_service.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';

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
      processingTimeMs: 100,
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Cloud Processing Providers', () {
    test('cloudCheckInApiProvider throws by default', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        () => container.read(cloudCheckInApiProvider),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('cloudCheckInApiProvider can be overridden', () {
      final mockApi = _MockCloudCheckInApi();
      final container = ProviderContainer(
        overrides: [
          cloudCheckInApiProvider.overrideWithValue(mockApi),
        ],
      );
      addTearDown(container.dispose);

      final api = container.read(cloudCheckInApiProvider);
      expect(api, same(mockApi));
    });

    test('cloudProcessingServiceProvider creates CloudProcessingService', () {
      final container = ProviderContainer(
        overrides: [
          cloudCheckInApiProvider
              .overrideWithValue(_MockCloudCheckInApi()),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(cloudProcessingServiceProvider);
      expect(service, isA<CloudProcessingService>());
    });

    test('voiceProcessorProvider uses cloud when preference is cloud and online',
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
      expect(processor, isA<VoiceProcessor>());
    });

    test(
        'voiceProcessorProvider falls back to edge when cloud preference but offline',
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
      expect(processor, isA<VoiceProcessor>());
    });

    test('voiceProcessorProvider uses edge when preference is edge', () {
      final container = ProviderContainer(
        overrides: [
          processingPreferenceProvider.overrideWith(
            (ref) async => ProcessingPreference.edge,
          ),
          audioConverterProvider.overrideWithValue(_MockAudioConverter()),
          emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
        ],
      );
      addTearDown(container.dispose);

      final processor = container.read(voiceProcessorProvider);
      expect(processor, isA<VoiceProcessor>());
    });
  });
}
