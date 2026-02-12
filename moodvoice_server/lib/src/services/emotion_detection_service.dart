import 'dart:math';
import 'dart:typed_data';

import '../generated/protocol.dart';

/// Server-side emotion detection service (Story 2.3, Task 2).
/// Simulated implementation — placeholder for real ML model integration
/// (Python FFI / gRPC to model server).
/// Must complete within 3 seconds (NFR1).
class EmotionDetectionService {
  EmotionDetectionService({Random? random, this.simulateDelay = true})
      : _random = random ?? Random();

  final Random _random;
  final bool simulateDelay;

  static const List<_EmotionProfile> _emotionProfiles = [
    _EmotionProfile('calm', 0.85),
    _EmotionProfile('content', 0.80),
    _EmotionProfile('focused', 0.78),
    _EmotionProfile('energized', 0.82),
    _EmotionProfile('mixed', 0.65),
    _EmotionProfile('tired', 0.72),
    _EmotionProfile('anxious', 0.70),
    _EmotionProfile('stressed', 0.75),
    _EmotionProfile('sad', 0.68),
    _EmotionProfile('overwhelmed', 0.60),
  ];

  /// Detect emotion from audio data.
  /// Returns [CloudEmotionResult] with primary emotion and confidence scores.
  /// Audio data is only read, never stored (NFR10).
  Future<CloudEmotionResult> detectEmotion(
    ByteData audioData,
    int durationMs,
  ) async {
    final stopwatch = Stopwatch()..start();

    // Simulate processing delay (real ML would take ~1-2s)
    if (simulateDelay) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    }

    // Select primary emotion (simulated)
    final profile = _emotionProfiles[_random.nextInt(_emotionProfiles.length)];

    // Generate confidence scores for all emotions
    final allEmotions = <String, double>{};
    for (final ep in _emotionProfiles) {
      if (ep.emotion == profile.emotion) {
        allEmotions[ep.emotion] = profile.baseConfidence +
            (_random.nextDouble() * 0.1); // primary gets highest
      } else {
        allEmotions[ep.emotion] =
            _random.nextDouble() * 0.3; // others get low scores
      }
    }

    stopwatch.stop();

    final primaryConfidence =
        profile.baseConfidence + (_random.nextDouble() * 0.1);

    // Extract secondary emotions: confidence > 0.5, excluding primary (Story 2.4)
    final secondaryEmotions = allEmotions.entries
        .where((e) => e.key != profile.emotion && e.value > 0.5)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final secondaryLabels =
        secondaryEmotions.take(2).map((e) => e.key).toList();

    // Calculate intensity from primary confidence (Story 2.4)
    final String intensity;
    if (primaryConfidence > 0.75) {
      intensity = 'strong';
    } else if (primaryConfidence >= 0.5) {
      intensity = 'moderate';
    } else {
      intensity = 'mild';
    }

    return CloudEmotionResult(
      primaryEmotion: profile.emotion,
      confidence: primaryConfidence,
      allEmotions: allEmotions,
      processingTimeMs: stopwatch.elapsedMilliseconds,
      secondaryEmotions: secondaryLabels,
      intensity: intensity,
    );
  }
}

class _EmotionProfile {
  const _EmotionProfile(this.emotion, this.baseConfidence);
  final String emotion;
  final double baseConfidence;
}
