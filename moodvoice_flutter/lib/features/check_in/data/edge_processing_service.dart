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
    final score = emotionToScore(detection.primaryEmotion);
    final toneLevel = _scoreToToneLevel(score);
    final coachResponse = _generateCoachResponse(
      detection.primaryEmotion,
      toneLevel,
    );

    return CheckInResult.now(
      readinessScore: score,
      emotionDetected: detection.primaryEmotion,
      processingType: 'edge',
      durationMs: durationMs,
      coachResponse: coachResponse,
    );
  }

  /// Map emotion label to readiness score (1-10)
  /// Matches VoiceProcessingService emotion profiles from Story 1.8
  static int emotionToScore(String emotion) {
    return switch (emotion) {
      'energized' => 9,
      'content' => 8,
      'calm' => 7,
      'focused' => 7,
      'mixed' => 5,
      'tired' => 4,
      'anxious' => 4,
      'stressed' => 3,
      'sad' => 2,
      'overwhelmed' => 1,
      _ => 5, // default to middle
    };
  }

  /// Map score to tone level
  String _scoreToToneLevel(int score) {
    if (score >= 6) return 'standard';
    if (score >= 3) return 'neutral';
    return 'clinical';
  }

  /// Generate coach response based on emotion and tone level
  String _generateCoachResponse(String emotion, String toneLevel) {
    return switch (toneLevel) {
      'standard' => "I'm hearing a steady energy in your voice today. "
          'You seem $emotion and ready to take things on.',
      'neutral' => 'I noticed some $emotion energy in your voice today. '
          "It's okay to have complex days.",
      'clinical' => 'I can hear this is a tough moment. '
          "Take it one step at a time, and know you don't have to face it alone.",
      _ => "I'm here and listening.",
    };
  }
}
