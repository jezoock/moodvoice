import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/edge_processing_service.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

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
  group('Edge Processing Providers', () {
    test('edgeProcessingServiceProvider creates EdgeProcessingService', () {
      final container = ProviderContainer(
        overrides: [
          audioConverterProvider.overrideWithValue(_MockAudioConverter()),
          emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(edgeProcessingServiceProvider);
      expect(service, isA<EdgeProcessingService>());
    });

    test('voiceProcessorProvider uses edge service when preference is edge',
        () async {
      final container = ProviderContainer(
        overrides: [
          audioConverterProvider.overrideWithValue(_MockAudioConverter()),
          emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
          processingPreferenceProvider.overrideWith(
            (ref) async => ProcessingPreference.edge,
          ),
        ],
      );
      addTearDown(container.dispose);

      final processor = container.read(voiceProcessorProvider);
      final result = await processor.processVoice(
        audioPath: '/test.m4a',
        processingType: 'edge',
        durationMs: 5000,
      );
      expect(result, isA<CheckInResult>());
      expect(result.processingType, equals('edge'));
    });

    test('voiceProcessorProvider uses mock service when preference is cloud',
        () async {
      final mockProcessingService = VoiceProcessingService(
        simulateDelay: false,
      );
      final container = ProviderContainer(
        overrides: [
          audioConverterProvider.overrideWithValue(_MockAudioConverter()),
          emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
          processingPreferenceProvider.overrideWith(
            (ref) async => ProcessingPreference.cloud,
          ),
          voiceProcessingServiceProvider
              .overrideWithValue(mockProcessingService),
        ],
      );
      addTearDown(container.dispose);

      final processor = container.read(voiceProcessorProvider);
      final result = await processor.processVoice(
        audioPath: '/test.m4a',
        processingType: 'cloud',
        durationMs: 5000,
      );
      expect(result, isA<CheckInResult>());
      // Cloud uses mock which may return 'edge' or 'cloud' depending on input
    });

    test(
        'voiceProcessorProvider defaults to edge when preference is null (not set)',
        () async {
      final container = ProviderContainer(
        overrides: [
          audioConverterProvider.overrideWithValue(_MockAudioConverter()),
          emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
          processingPreferenceProvider.overrideWith((ref) async => null),
        ],
      );
      addTearDown(container.dispose);

      final processor = container.read(voiceProcessorProvider);
      final result = await processor.processVoice(
        audioPath: '/test.m4a',
        processingType: 'edge',
        durationMs: 5000,
      );
      expect(result, isA<CheckInResult>());
      expect(result.processingType, equals('edge'));
    });

    test('audioPreprocessorProvider creates AudioPreprocessor', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final preprocessor = container.read(audioPreprocessorProvider);
      expect(preprocessor, isA<AudioPreprocessor>());
    });

    test('audioConverterProvider can be overridden', () {
      final mock = _MockAudioConverter();
      final container = ProviderContainer(
        overrides: [
          audioConverterProvider.overrideWithValue(mock),
        ],
      );
      addTearDown(container.dispose);

      final converter = container.read(audioConverterProvider);
      expect(converter, same(mock));
    });

    test('emotionDetectorProvider can be overridden', () {
      final mock = _MockEmotionDetector();
      final container = ProviderContainer(
        overrides: [
          emotionDetectorProvider.overrideWithValue(mock),
        ],
      );
      addTearDown(container.dispose);

      final detector = container.read(emotionDetectorProvider);
      expect(detector, same(mock));
    });

    test('voiceProcessorProvider is a VoiceProcessor', () {
      final container = ProviderContainer(
        overrides: [
          audioConverterProvider.overrideWithValue(_MockAudioConverter()),
          emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
          processingPreferenceProvider.overrideWith(
            (ref) async => ProcessingPreference.edge,
          ),
        ],
      );
      addTearDown(container.dispose);

      final processor = container.read(voiceProcessorProvider);
      expect(processor, isA<VoiceProcessor>());
    });
  });
}
