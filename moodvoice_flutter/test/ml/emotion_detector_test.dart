import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';

void main() {
  group('EmotionDetector', () {
    test('EmotionDetector is abstract with required methods', () {
      final detector = _MockEmotionDetector();
      expect(detector, isA<EmotionDetector>());
    });

    test('detectEmotion returns EmotionDetectionResult', () async {
      final detector = _MockEmotionDetector();
      final features = [
        List<double>.filled(13, 0),
        List<double>.filled(13, 0),
      ];
      final result = await detector.detectEmotion(features);
      expect(result, isA<EmotionDetectionResult>());
    });

    test('result contains valid primary emotion', () async {
      final detector = _MockEmotionDetector();
      final features = [List<double>.filled(13, 0)];
      final result = await detector.detectEmotion(features);
      expect(result.primaryEmotion, isNotEmpty);
    });

    test('result confidence is between 0 and 1', () async {
      final detector = _MockEmotionDetector();
      final features = [List<double>.filled(13, 0)];
      final result = await detector.detectEmotion(features);
      expect(result.confidence, greaterThanOrEqualTo(0));
      expect(result.confidence, lessThanOrEqualTo(1));
    });

    test('result contains processing time', () async {
      final detector = _MockEmotionDetector();
      final features = [List<double>.filled(13, 0)];
      final result = await detector.detectEmotion(features);
      expect(result.processingTimeMs, greaterThanOrEqualTo(0));
    });

    test('dispose can be called without error', () async {
      final detector = _MockEmotionDetector();
      await detector.dispose();
      expect(detector.disposed, isTrue);
    });

    test('init can be called without error', () async {
      final detector = _MockEmotionDetector();
      await detector.init();
      expect(detector.initialized, isTrue);
    });

    test('emotionLabels returns list of supported emotions', () {
      expect(EmotionDetector.emotionLabels, isNotEmpty);
      expect(EmotionDetector.emotionLabels, contains('calm'));
    });
  });
}

class _MockEmotionDetector implements EmotionDetector {
  bool disposed = false;
  bool initialized = false;

  @override
  Future<void> init() async {
    initialized = true;
  }

  @override
  Future<EmotionDetectionResult> detectEmotion(
    List<List<double>> mfccFeatures,
  ) async {
    return const EmotionDetectionResult(
      primaryEmotion: 'calm',
      confidence: 0.85,
      allEmotions: {'calm': 0.85, 'content': 0.15},
      processingTimeMs: 50,
    );
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}
