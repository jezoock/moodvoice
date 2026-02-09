import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';

/// Abstract interface for emotion detection from MFCC features (Story 2.2)
/// Implementations wrap platform-specific ML runtimes (TFLite, mock, etc.)
/// Per architecture: `lib/ml/emotion_detector.dart` with `models/` and `preprocessors/`
abstract class EmotionDetector {
  /// Emotion labels supported by the model
  static const List<String> emotionLabels = [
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

  /// Initialize the detector (load model, allocate resources)
  Future<void> init();

  /// Detect emotion from MFCC feature matrix [numFrames, numCoefficients]
  Future<EmotionDetectionResult> detectEmotion(
    List<List<double>> mfccFeatures,
  );

  /// Release resources (close interpreter, free memory)
  Future<void> dispose();
}
