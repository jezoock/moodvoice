import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/edge_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

class MockAudioConverter implements AudioConverter {
  List<double> samples = List<double>.filled(16000, 0);
  int sampleRate = 16000;
  bool called = false;
  bool shouldFail = false;

  @override
  Future<(List<double>, int)> convertToPcm(String filePath) async {
    called = true;
    if (shouldFail) throw Exception('Audio read failed');
    return (samples, sampleRate);
  }
}

class MockEmotionDetector implements EmotionDetector {
  bool initCalled = false;
  bool detectCalled = false;
  bool disposeCalled = false;
  bool shouldFail = false;
  EmotionDetectionResult? resultOverride;

  @override
  Future<void> init() async {
    initCalled = true;
  }

  @override
  Future<EmotionDetectionResult> detectEmotion(
    List<List<double>> mfccFeatures,
  ) async {
    detectCalled = true;
    if (shouldFail) throw Exception('Inference failed');
    return resultOverride ??
        const EmotionDetectionResult(
          primaryEmotion: 'calm',
          confidence: 0.85,
          allEmotions: {'calm': 0.85, 'content': 0.15},
          processingTimeMs: 100,
        );
  }

  @override
  Future<void> dispose() async {
    disposeCalled = true;
  }
}

void main() {
  late MockAudioConverter mockConverter;
  late AudioPreprocessor preprocessor;
  late MockEmotionDetector mockDetector;
  late EdgeProcessingService service;

  setUp(() {
    mockConverter = MockAudioConverter();
    preprocessor = AudioPreprocessor();
    mockDetector = MockEmotionDetector();
    service = EdgeProcessingService(
      converter: mockConverter,
      preprocessor: preprocessor,
      detector: mockDetector,
    );
  });

  group('EdgeProcessingService', () {
    test('processAudio returns CheckInResult', () async {
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result, isA<CheckInResult>());
    });

    test('processAudio sets processingType to edge', () async {
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.processingType, equals('edge'));
    });

    test('processAudio passes durationMs to result', () async {
      final result = await service.processAudio('/test.m4a', 12345);
      expect(result.durationMs, equals(12345));
    });

    test('processAudio uses converter to read audio', () async {
      await service.processAudio('/test.m4a', 5000);
      expect(mockConverter.called, isTrue);
    });

    test('processAudio uses detector for inference', () async {
      await service.processAudio('/test.m4a', 5000);
      expect(mockDetector.detectCalled, isTrue);
    });

    test('processAudio maps detected emotion to result', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'anxious',
        confidence: 0.7,
        allEmotions: {'anxious': 0.7, 'stressed': 0.3},
        processingTimeMs: 150,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.emotionDetected, equals('anxious'));
    });

    test('processAudio maps emotion to readiness score', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.9,
        allEmotions: {'calm': 0.9},
        processingTimeMs: 100,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      // calm maps to score 7-8 range (standard tone)
      expect(result.readinessScore, greaterThanOrEqualTo(1));
      expect(result.readinessScore, lessThanOrEqualTo(10));
    });

    test('processAudio generates coach response', () async {
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.coachResponse, isNotEmpty);
    });

    test('processAudio throws on converter failure', () async {
      mockConverter.shouldFail = true;
      expect(
        () => service.processAudio('/test.m4a', 5000),
        throwsException,
      );
    });

    test('processAudio throws on detector failure', () async {
      mockDetector.shouldFail = true;
      expect(
        () => service.processAudio('/test.m4a', 5000),
        throwsException,
      );
    });

    test('result timestamp is recent', () async {
      final before = DateTime.now().toUtc();
      final result = await service.processAudio('/test.m4a', 5000);
      final after = DateTime.now().toUtc();
      expect(result.timestamp.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);
      expect(result.timestamp.isBefore(after.add(const Duration(seconds: 1))), isTrue);
    });

    test('emotion score mapping covers all detector emotions', () {
      // Verify all emotions in EmotionDetector.emotionLabels have score mappings
      for (final emotion in EmotionDetector.emotionLabels) {
        final score = EdgeProcessingService.emotionToScore(emotion);
        expect(score, greaterThanOrEqualTo(1));
        expect(score, lessThanOrEqualTo(10));
      }
    });

    // Story 2.4 — Nuance extraction in edge pipeline
    test('processAudio extracts secondary emotions from allEmotions', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'anxious',
        confidence: 0.8,
        allEmotions: {
          'anxious': 0.8,
          'stressed': 0.65,
          'tired': 0.55,
          'calm': 0.1,
        },
        processingTimeMs: 150,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.secondaryEmotions, equals(['stressed', 'tired']));
    });

    test('processAudio returns empty secondary when none above threshold', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85, 'content': 0.3, 'focused': 0.2},
        processingTimeMs: 100,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.secondaryEmotions, isEmpty);
    });

    test('processAudio calculates intensity from confidence', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'anxious',
        confidence: 0.8,
        allEmotions: {'anxious': 0.8},
        processingTimeMs: 100,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.intensity, equals('strong'));
    });

    test('processAudio passes through confidence value', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.65,
        allEmotions: {'calm': 0.65},
        processingTimeMs: 100,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.confidence, equals(0.65));
      expect(result.intensity, equals('moderate'));
    });

    test('processAudio mild intensity for low confidence', () async {
      mockDetector.resultOverride = const EmotionDetectionResult(
        primaryEmotion: 'mixed',
        confidence: 0.4,
        allEmotions: {'mixed': 0.4, 'tired': 0.3},
        processingTimeMs: 100,
      );
      final result = await service.processAudio('/test.m4a', 5000);
      expect(result.intensity, equals('mild'));
      expect(result.confidence, equals(0.4));
    });
  });
}
