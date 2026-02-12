import 'package:moodvoice_flutter/features/check_in/data/emotion_mapping.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

/// On-device edge voice processing pipeline (Story 2.2)
/// Pipeline: audio file → PCM → MFCC → TFLite → CheckInResult
/// Voice data never leaves the device (NFR9)
class EdgeProcessingService {
  EdgeProcessingService({
    required this.converter,
    required this.preprocessor,
    required this.detector,
  });

  final AudioConverter converter;
  final AudioPreprocessor preprocessor;
  final EmotionDetector detector;

  /// Total processing time of the last `processAudio` call in milliseconds.
  /// Useful for performance monitoring and NFR1 compliance (< 2000ms budget).
  int lastProcessingTimeMs = 0;

  /// Process audio file through the full edge pipeline.
  /// Returns a CheckInResult with emotion detection and readiness score.
  /// Audio file is NOT deleted here — caller is responsible for cleanup.
  Future<CheckInResult> processAudio(String audioPath, int durationMs) async {
    final stopwatch = Stopwatch()..start();

    // Step 1: Convert audio to PCM
    final (samples, sampleRate) = await converter.convertToPcm(audioPath);

    // Step 2: Extract MFCC features
    final mfccFeatures = preprocessor.extractFeatures(samples, sampleRate);

    // Step 3: Run emotion detection
    final detectionResult = await detector.detectEmotion(mfccFeatures);

    stopwatch.stop();
    lastProcessingTimeMs = stopwatch.elapsedMilliseconds;

    // Step 4: Map to CheckInResult
    return _mapToCheckInResult(detectionResult, durationMs);
  }

  /// Map emotion detection result to CheckInResult
  CheckInResult _mapToCheckInResult(
    EmotionDetectionResult detection,
    int durationMs,
  ) {
    final secondaryEmotions = EmotionMapping.extractSecondaryEmotions(
      detection.allEmotions,
      detection.primaryEmotion,
    );
    final intensity = EmotionMapping.calculateIntensity(detection.confidence);

    return EmotionMapping.createResult(
      emotion: detection.primaryEmotion,
      processingType: 'edge',
      durationMs: durationMs,
      secondaryEmotions: secondaryEmotions,
      intensity: intensity,
      confidence: detection.confidence,
    );
  }

  /// Map emotion label to readiness score (1-10)
  /// Delegates to shared EmotionMapping utility.
  static int emotionToScore(String emotion) {
    return EmotionMapping.emotionToScore(emotion);
  }
}
