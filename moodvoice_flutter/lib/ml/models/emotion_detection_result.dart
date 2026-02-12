import 'package:flutter/foundation.dart' show immutable;

/// Intensity level of the primary detected emotion (Story 2.4)
enum EmotionIntensity {
  mild,
  moderate,
  strong;

  /// Derive intensity from primary emotion confidence level
  factory EmotionIntensity.fromConfidence(double confidence) {
    if (confidence > 0.75) return EmotionIntensity.strong;
    if (confidence >= 0.5) return EmotionIntensity.moderate;
    return EmotionIntensity.mild;
  }
}

/// Typed representation of an emotion with its confidence score (Story 2.4)
@immutable
class EmotionScore {
  const EmotionScore({required this.emotion, required this.confidence});

  factory EmotionScore.fromJson(Map<String, dynamic> json) {
    return EmotionScore(
      emotion: json['emotion'] as String,
      confidence: (json['confidence'] as num).toDouble(),
    );
  }

  final String emotion;
  final double confidence;

  Map<String, dynamic> toJson() => {
        'emotion': emotion,
        'confidence': confidence,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EmotionScore &&
        other.emotion == emotion &&
        other.confidence == confidence;
  }

  @override
  int get hashCode => Object.hash(emotion, confidence);

  @override
  String toString() => 'EmotionScore($emotion: $confidence)';
}

/// Result of on-device emotion detection via TFLite (Story 2.2, extended Story 2.4)
@immutable
class EmotionDetectionResult {
  const EmotionDetectionResult({
    required this.primaryEmotion,
    required this.confidence,
    required this.allEmotions,
    required this.processingTimeMs,
    this.secondaryEmotions = const [],
    this.intensity = EmotionIntensity.moderate,
  });

  factory EmotionDetectionResult.fromJson(Map<String, dynamic> json) {
    return EmotionDetectionResult(
      primaryEmotion: json['primaryEmotion'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      allEmotions: (json['allEmotions'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toDouble())),
      processingTimeMs: json['processingTimeMs'] as int,
      secondaryEmotions: (json['secondaryEmotions'] as List<dynamic>?)
              ?.map((e) => EmotionScore.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      intensity: json['intensity'] != null
          ? EmotionIntensity.values.byName(json['intensity'] as String)
          : EmotionIntensity.moderate,
    );
  }

  final String primaryEmotion;
  final double confidence;
  final Map<String, double> allEmotions;
  final int processingTimeMs;
  final List<EmotionScore> secondaryEmotions;
  final EmotionIntensity intensity;

  EmotionDetectionResult copyWith({
    String? primaryEmotion,
    double? confidence,
    Map<String, double>? allEmotions,
    int? processingTimeMs,
    List<EmotionScore>? secondaryEmotions,
    EmotionIntensity? intensity,
  }) {
    return EmotionDetectionResult(
      primaryEmotion: primaryEmotion ?? this.primaryEmotion,
      confidence: confidence ?? this.confidence,
      allEmotions: allEmotions ?? this.allEmotions,
      processingTimeMs: processingTimeMs ?? this.processingTimeMs,
      secondaryEmotions: secondaryEmotions ?? this.secondaryEmotions,
      intensity: intensity ?? this.intensity,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primaryEmotion': primaryEmotion,
      'confidence': confidence,
      'allEmotions': allEmotions,
      'processingTimeMs': processingTimeMs,
      'secondaryEmotions': secondaryEmotions.map((e) => e.toJson()).toList(),
      'intensity': intensity.name,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! EmotionDetectionResult) return false;
    return primaryEmotion == other.primaryEmotion &&
        confidence == other.confidence &&
        processingTimeMs == other.processingTimeMs &&
        _mapsEqual(allEmotions, other.allEmotions) &&
        _listsEqual(secondaryEmotions, other.secondaryEmotions) &&
        intensity == other.intensity;
  }

  @override
  int get hashCode => Object.hash(
        primaryEmotion,
        confidence,
        processingTimeMs,
        Object.hashAll(allEmotions.entries),
        Object.hashAll(secondaryEmotions),
        intensity,
      );

  @override
  String toString() =>
      'EmotionDetectionResult(primaryEmotion: $primaryEmotion, '
      'confidence: $confidence, intensity: ${intensity.name}, '
      'processingTimeMs: $processingTimeMs)';

  static bool _mapsEqual(Map<String, double> a, Map<String, double> b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (a[key] != b[key]) return false;
    }
    return true;
  }

  static bool _listsEqual(List<EmotionScore> a, List<EmotionScore> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
