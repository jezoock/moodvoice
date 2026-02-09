import 'package:flutter/foundation.dart' show immutable;

/// Result of on-device emotion detection via TFLite (Story 2.2)
@immutable
class EmotionDetectionResult {
  const EmotionDetectionResult({
    required this.primaryEmotion,
    required this.confidence,
    required this.allEmotions,
    required this.processingTimeMs,
  });

  factory EmotionDetectionResult.fromJson(Map<String, dynamic> json) {
    return EmotionDetectionResult(
      primaryEmotion: json['primaryEmotion'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      allEmotions: (json['allEmotions'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toDouble())),
      processingTimeMs: json['processingTimeMs'] as int,
    );
  }

  final String primaryEmotion;
  final double confidence;
  final Map<String, double> allEmotions;
  final int processingTimeMs;

  EmotionDetectionResult copyWith({
    String? primaryEmotion,
    double? confidence,
    Map<String, double>? allEmotions,
    int? processingTimeMs,
  }) {
    return EmotionDetectionResult(
      primaryEmotion: primaryEmotion ?? this.primaryEmotion,
      confidence: confidence ?? this.confidence,
      allEmotions: allEmotions ?? this.allEmotions,
      processingTimeMs: processingTimeMs ?? this.processingTimeMs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primaryEmotion': primaryEmotion,
      'confidence': confidence,
      'allEmotions': allEmotions,
      'processingTimeMs': processingTimeMs,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! EmotionDetectionResult) return false;
    return primaryEmotion == other.primaryEmotion &&
        confidence == other.confidence &&
        processingTimeMs == other.processingTimeMs &&
        _mapsEqual(allEmotions, other.allEmotions);
  }

  @override
  int get hashCode => Object.hash(
        primaryEmotion,
        confidence,
        processingTimeMs,
        Object.hashAll(allEmotions.entries),
      );

  @override
  String toString() =>
      'EmotionDetectionResult(primaryEmotion: $primaryEmotion, '
      'confidence: $confidence, processingTimeMs: $processingTimeMs)';

  static bool _mapsEqual(Map<String, double> a, Map<String, double> b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (a[key] != b[key]) return false;
    }
    return true;
  }
}
