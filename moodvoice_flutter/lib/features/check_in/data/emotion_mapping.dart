import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Shared emotion-to-score mapping and coach response generation (Story 2.3).
/// Enhanced with emotion-specific responses per tone level (Story 2.7).
/// Extracted from EdgeProcessingService to avoid duplication with CloudProcessingService.
class EmotionMapping {
  /// Map emotion label to readiness score (1-10)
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
  static String scoreToToneLevel(int score) {
    if (score >= 6) return 'standard';
    if (score >= 3) return 'neutral';
    return 'clinical';
  }

  /// Generate coach response based on emotion and tone level (Story 2.7).
  /// Now produces emotion-specific responses instead of generic per-tone templates.
  static String generateCoachResponse(String emotion, String toneLevel) {
    final templates = _responseTemplates[toneLevel]?[emotion] ??
        _responseTemplates[toneLevel]?['_default'] ??
        _fallbackResponses;
    return templates[0];
  }

  /// Generate enhanced coach response with intensity and secondary emotion
  /// context (Story 2.7, Task 1.2).
  static String generateEnhancedCoachResponse(
    String emotion,
    String toneLevel, {
    String intensity = 'moderate',
    List<String> secondaryEmotions = const [],
    int variationIndex = 0,
  }) {
    final templates = _responseTemplates[toneLevel]?[emotion] ??
        _responseTemplates[toneLevel]?['_default'] ??
        _fallbackResponses;
    final idx = variationIndex % templates.length;
    var response = templates[idx];

    // Modulate with intensity
    response = _applyIntensity(response, emotion, intensity);

    // Append secondary emotions context
    if (secondaryEmotions.isNotEmpty) {
      response = _appendSecondary(response, secondaryEmotions, toneLevel);
    }

    return response;
  }

  /// Apply intensity modulation to the response text
  static String _applyIntensity(
    String response,
    String emotion,
    String intensity,
  ) {
    if (intensity == 'moderate') return response;

    final descriptor = switch (intensity) {
      'strong' => 'strong',
      'mild' => 'gentle',
      _ => '',
    };
    if (descriptor.isEmpty) return response;

    // Replace the emotion reference with intensity-qualified version
    // Look for patterns like "calm energy" or "calm, steady energy"
    final emotionLower = emotion.toLowerCase();
    final idx = response.toLowerCase().indexOf(emotionLower);
    if (idx >= 0) {
      final before = response.substring(0, idx);
      final after = response.substring(idx + emotionLower.length);
      return '$before$descriptor $emotionLower$after';
    }
    return response;
  }

  /// Append secondary emotions context
  static String _appendSecondary(
    String response,
    List<String> secondaryEmotions,
    String toneLevel,
  ) {
    final connector = switch (toneLevel) {
      'standard' => 'I also sense some',
      'neutral' => 'There are also hints of',
      'clinical' => 'I can also sense',
      _ => 'I also notice',
    };

    final emotionText = secondaryEmotions.length == 1
        ? secondaryEmotions[0]
        : '${secondaryEmotions[0]} and ${secondaryEmotions[1]}';

    return '$response $connector $emotionText.';
  }

  /// Extract secondary emotions: confidence > 0.5, excluding primary, sorted desc, max 2
  static List<String> extractSecondaryEmotions(
    Map<String, double> allEmotions,
    String primary,
  ) {
    final entries = allEmotions.entries
        .where((e) => e.key != primary && e.value > 0.5)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(2).map((e) => e.key).toList();
  }

  /// Calculate intensity from primary confidence
  static String calculateIntensity(double confidence) {
    if (confidence > 0.75) return 'strong';
    if (confidence >= 0.5) return 'moderate';
    return 'mild';
  }

  /// Create a CheckInResult from an emotion label (used by both edge and cloud)
  static CheckInResult createResult({
    required String emotion,
    required String processingType,
    required int durationMs,
    List<String> secondaryEmotions = const [],
    String intensity = 'moderate',
    double confidence = 0.7,
  }) {
    final score = emotionToScore(emotion);
    final toneLevel = scoreToToneLevel(score);
    final coachResponse = generateEnhancedCoachResponse(
      emotion,
      toneLevel,
      intensity: intensity,
      secondaryEmotions: secondaryEmotions,
    );

    return CheckInResult.now(
      readinessScore: score,
      emotionDetected: emotion,
      processingType: processingType,
      durationMs: durationMs,
      coachResponse: coachResponse,
      secondaryEmotions: secondaryEmotions,
      intensity: intensity,
      confidence: confidence,
    );
  }

  // ── Emotion-specific response templates (Story 2.7) ──
  // Structure: toneLevel → emotion → List<String> (2+ variants)
  // All responses use "I'm hearing" voice for consistent "Quiet Coach" personality.

  static const List<String> _fallbackResponses = ["I'm here and listening."];

  static const Map<String, Map<String, List<String>>> _responseTemplates = {
    'standard': {
      'energized': [
        "I'm hearing vibrant, energized energy today. That's a wonderful sign \u2014 channel it into something that matters to you.",
        "I'm hearing energized, upbeat energy in your voice. Ride that momentum and make the most of it.",
      ],
      'content': [
        "I'm hearing content, settled energy. That's a strong foundation to carry forward.",
        "I'm hearing content, peaceful energy today. This kind of balance is worth appreciating.",
      ],
      'calm': [
        "I'm hearing calm, steady energy today. That's a good foundation to build on.",
        "I'm hearing calm, grounded energy in your voice. You're in a solid place right now.",
      ],
      'focused': [
        "I'm hearing focused, clear-headed energy. You're dialed in and ready to take things on.",
        "I'm hearing focused, purposeful energy today. That clarity will serve you well.",
      ],
      'mixed': [
        "I'm hearing mixed energy, but that's part of being human. You're doing well overall.",
        "I'm hearing mixed signals today, and that's okay. Give yourself space to settle in.",
      ],
      'tired': [
        "I'm hearing tired energy, but you're still showing up. That counts for a lot.",
        "I'm hearing tired energy in your voice. Rest when you can \u2014 you've earned it.",
      ],
      'anxious': [
        "I'm hearing anxious energy. Take a breath \u2014 you're more capable than the worry tells you.",
        "I'm hearing anxious energy today. Remember, you've navigated moments like this before.",
      ],
      'stressed': [
        "I'm hearing stressed energy. You're carrying a lot, but you're handling it.",
        "I'm hearing stressed energy in your voice. Take it one step at a time \u2014 you've got this.",
      ],
      'sad': [
        "I'm hearing sadness in your voice. It's okay to feel this \u2014 let yourself process.",
        "I'm hearing sad energy today. These feelings are valid, and they will pass.",
      ],
      'overwhelmed': [
        "I'm hearing overwhelmed energy. One thing at a time \u2014 you've got this.",
        "I'm hearing overwhelmed energy in your voice. Step back, breathe, and take it piece by piece.",
      ],
      '_default': [
        "I'm hearing your energy today. You're doing well.",
      ],
    },
    'neutral': {
      'energized': [
        "I'm hearing energized energy in your voice today. That's real \u2014 use it where it feels right.",
        "I'm hearing energized energy. Let it guide you, but pace yourself.",
      ],
      'content': [
        "I'm hearing content energy today. That's a solid place to be right now.",
        "I'm hearing content, settled energy. No need to overthink it \u2014 just be.",
      ],
      'calm': [
        "I'm hearing calm energy in your voice today. Take it as it comes.",
        "I'm hearing calm energy. That's a steady place \u2014 stay with it.",
      ],
      'focused': [
        "I'm hearing focused energy today. That clarity is useful \u2014 trust it.",
        "I'm hearing focused energy in your voice. You know what needs your attention.",
      ],
      'mixed': [
        "I'm hearing mixed energy today. That's real, and it's okay to sit with it.",
        "I'm hearing mixed signals in your voice. Complex days are part of the picture.",
      ],
      'tired': [
        "I'm hearing tired energy. Your body is telling you something \u2014 listen to it.",
        "I'm hearing tired energy today. It's okay to slow down when you need to.",
      ],
      'anxious': [
        "I'm hearing anxious energy. That's real, and it's okay to sit with it.",
        "I'm hearing anxious energy in your voice. Name it, and let it be for now.",
      ],
      'stressed': [
        "I'm hearing stressed energy today. You're working through something \u2014 that takes strength.",
        "I'm hearing stressed energy. Take one thing off your plate if you can.",
      ],
      'sad': [
        "I'm hearing sad energy in your voice. It's okay to not be okay right now.",
        "I'm hearing sad energy today. You don't have to push through everything.",
      ],
      'overwhelmed': [
        "I'm hearing overwhelmed energy. That's a lot to carry \u2014 be honest about your limits.",
        "I'm hearing overwhelmed energy today. You don't have to solve everything right now.",
      ],
      '_default': [
        "I'm hearing your energy today. It's okay to have complex days.",
      ],
    },
    'clinical': {
      'energized': [
        "I'm hearing energized energy, even in a difficult time. Hold onto what feels steady right now.",
        "I'm hearing energized energy in your voice. Take it moment by moment.",
      ],
      'content': [
        "I'm hearing content energy today. That's a gentle sign \u2014 take it one moment at a time.",
        "I'm hearing content energy. Let yourself be where you are right now.",
      ],
      'calm': [
        "I'm hearing calm energy in your voice. That steadiness matters \u2014 lean into it gently.",
        "I'm hearing calm energy. You're finding ground, even when things are hard.",
      ],
      'focused': [
        "I'm hearing focused energy today. Use that clarity gently \u2014 one step at a time.",
        "I'm hearing focused energy. Stay with what feels manageable right now.",
      ],
      'mixed': [
        "I'm hearing mixed energy right now. Take it one moment at a time \u2014 you don't have to sort it all out.",
        "I'm hearing mixed energy in your voice. It's okay to feel uncertain right now.",
      ],
      'tired': [
        "I'm hearing tired energy. Rest is not giving up \u2014 it's part of getting through.",
        "I'm hearing tired energy in your voice. Be gentle with yourself right now.",
      ],
      'anxious': [
        "I'm hearing anxious energy right now. Take it one moment at a time \u2014 you're not alone in this.",
        "I'm hearing anxious energy. Ground yourself in what's right here, right now.",
      ],
      'stressed': [
        "I'm hearing stressed energy. You're carrying something heavy \u2014 you don't have to do it alone.",
        "I'm hearing stressed energy in your voice. Let yourself set something down, even briefly.",
      ],
      'sad': [
        "I'm hearing real sadness right now. Take it one moment at a time \u2014 you're not alone.",
        "I'm hearing sad energy in your voice. It's okay to feel this deeply \u2014 help is here if you need it.",
      ],
      'overwhelmed': [
        "I'm hearing real difficulty right now. Take it one moment at a time \u2014 you're not alone.",
        "I'm hearing overwhelmed energy. You don't have to face this alone \u2014 reach out if you need to.",
      ],
      '_default': [
        "I'm hearing that this is a tough moment. Take it one step at a time, and know you don't have to face it alone.",
      ],
    },
  };
}
