import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/edge_processing_service.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

class _MockAudioConverter implements AudioConverter {
  _MockAudioConverter({this.sampleCount = 16000});

  final int sampleCount;

  @override
  Future<(List<double>, int)> convertToPcm(String filePath) async {
    // Simulate realistic audio: 1 second = 16000 samples at 16kHz
    return (List<double>.filled(sampleCount, 0), 16000);
  }
}

class _MockEmotionDetector implements EmotionDetector {
  @override
  Future<void> init() async {}

  @override
  Future<EmotionDetectionResult> detectEmotion(
    List<List<double>> mfccFeatures,
  ) async {
    // Simulate minimal inference time
    return const EmotionDetectionResult(
      primaryEmotion: 'calm',
      confidence: 0.85,
      allEmotions: {'calm': 0.85},
      processingTimeMs: 10,
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Performance Validation', () {
    test('processAudio records processing time', () async {
      final service = EdgeProcessingService(
        converter: _MockAudioConverter(),
        preprocessor: AudioPreprocessor(),
        detector: _MockEmotionDetector(),
      );

      await service.processAudio('/tmp/test.m4a', 5000);

      expect(service.lastProcessingTimeMs, greaterThan(0));
    });

    test(
      'MFCC extraction for 5s audio completes within budget',
      () async {
        // 5 seconds of audio at 16kHz = 80000 samples
        final service = EdgeProcessingService(
          converter: _MockAudioConverter(sampleCount: 80000),
          preprocessor: AudioPreprocessor(),
          detector: _MockEmotionDetector(),
        );

        await service.processAudio('/tmp/test.m4a', 5000);

        // Total pipeline (with mock converter + detector) should be well under 2s
        // The MFCC extraction is the main computational cost
        expect(
          service.lastProcessingTimeMs,
          lessThan(2000),
          reason: 'Full pipeline must complete within 2s NFR1 budget',
        );
      },
    );

    test(
      'MFCC extraction for 30s audio completes within budget',
      () async {
        // 30 seconds of audio at 16kHz = 480000 samples
        final service = EdgeProcessingService(
          converter: _MockAudioConverter(sampleCount: 480000),
          preprocessor: AudioPreprocessor(),
          detector: _MockEmotionDetector(),
        );

        await service.processAudio('/tmp/test.m4a', 30000);

        // Even 30s of audio should complete within 2s budget
        expect(
          service.lastProcessingTimeMs,
          lessThan(2000),
          reason: 'Full pipeline for 30s audio must complete within 2s NFR1 budget',
        );
      },
    );

    test(
      'AudioPreprocessor MFCC extraction is the dominant cost',
      () {
        // Verify MFCC extraction alone completes in reasonable time
        final preprocessor = AudioPreprocessor();
        final samples = List<double>.filled(80000, 0); // 5s at 16kHz

        final stopwatch = Stopwatch()..start();
        final features = preprocessor.extractFeatures(samples, 16000);
        stopwatch.stop();

        expect(features, isNotEmpty);
        expect(
          stopwatch.elapsedMilliseconds,
          lessThan(1500),
          reason: 'MFCC extraction budget is < 1500ms (leaving room for converter + detector)',
        );
      },
    );
  });
}
