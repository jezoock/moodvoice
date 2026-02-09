import 'dart:math';

import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Mock voice processing service for first check-in (Story 1.8, Task 3)
/// IMPORTANT: This is a MOCK/STUB implementation for onboarding.
/// Real edge (TFLite) processing is Story 2.2, cloud processing is Story 2.3.
/// The interface is designed for clean swap-out when real implementations arrive.
class VoiceProcessingService {
  VoiceProcessingService({Random? random, this.simulateDelay = true})
      : _random = random ?? Random();

  final Random _random;
  final bool simulateDelay;

  /// Simulated emotions with weights for realistic distribution
  static const List<_EmotionProfile> _emotionProfiles = [
    _EmotionProfile('calm', 7, 8, 'standard'),
    _EmotionProfile('content', 7, 9, 'standard'),
    _EmotionProfile('focused', 6, 8, 'standard'),
    _EmotionProfile('energized', 8, 10, 'standard'),
    _EmotionProfile('mixed', 4, 6, 'neutral'),
    _EmotionProfile('tired', 4, 5, 'neutral'),
    _EmotionProfile('anxious', 3, 5, 'neutral'),
    _EmotionProfile('stressed', 3, 4, 'neutral'),
    _EmotionProfile('sad', 2, 3, 'clinical'),
    _EmotionProfile('overwhelmed', 1, 2, 'clinical'),
  ];

  /// Coach response templates per tone level
  static const Map<String, List<String>> _coachResponses = {
    'standard': [
      "I'm hearing a steady energy in your voice today. You seem grounded and ready to take things on.",
      "Your voice has a calm confidence to it. It sounds like you're in a good place right now.",
      "I'm picking up on a positive flow in how you're speaking. That energy is worth noticing.",
    ],
    'neutral': [
      "I noticed some mixed signals in your voice today. It's okay to have complex days.",
      "Your voice tells me today might be a bit of a mixed bag. That's completely normal.",
      "I'm hearing some tension alongside steadiness. Complex emotions are part of being human.",
    ],
    'clinical': [
      "I'm picking up on some heaviness in your voice. Remember, reaching out is a sign of strength.",
      "Your voice is telling me today feels hard. I want you to know that's valid, and support is available.",
      "I can hear this is a tough moment. Take it one step at a time, and know you don't have to face it alone.",
    ],
  };

  /// Process a voice recording and return a check-in result
  /// Simulates edge (2s) or cloud (3s) processing delay
  /// [audioPath] - path to the recorded audio file
  /// [processingType] - 'edge' or 'cloud'
  /// [durationMs] - recording duration in milliseconds
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) async {
    // Simulate processing delay per NFR1
    if (simulateDelay) {
      final delay = processingType == 'edge'
          ? const Duration(seconds: 2)
          : const Duration(seconds: 3);
      await Future<void>.delayed(delay);
    }

    // Select a random emotion profile
    final profile = _emotionProfiles[_random.nextInt(_emotionProfiles.length)];

    // Generate score within the profile's range
    final scoreRange = profile.maxScore - profile.minScore;
    final readinessScore =
        profile.minScore + (scoreRange > 0 ? _random.nextInt(scoreRange + 1) : 0);

    // Select coach response based on tone level
    final responses = _coachResponses[profile.toneLevel]!;
    final coachResponse = responses[_random.nextInt(responses.length)];

    return CheckInResult.now(
      readinessScore: readinessScore,
      emotionDetected: profile.emotion,
      processingType: processingType,
      durationMs: durationMs,
      coachResponse: coachResponse,
    );
  }
}

/// Internal emotion profile for mock processing
class _EmotionProfile {
  const _EmotionProfile(
    this.emotion,
    this.minScore,
    this.maxScore,
    this.toneLevel,
  );

  final String emotion;
  final int minScore;
  final int maxScore;
  final String toneLevel;
}
