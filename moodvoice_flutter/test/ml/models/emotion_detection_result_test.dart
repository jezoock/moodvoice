import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';

void main() {
  group('EmotionDetectionResult', () {
    test('creates with required fields', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85, 'content': 0.1, 'anxious': 0.05},
        processingTimeMs: 150,
      );
      expect(result.primaryEmotion, equals('calm'));
      expect(result.confidence, equals(0.85));
      expect(result.processingTimeMs, equals(150));
    });

    test('defaults secondaryEmotions to empty list', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      expect(result.secondaryEmotions, isEmpty);
    });

    test('defaults intensity to moderate', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      expect(result.intensity, equals(EmotionIntensity.moderate));
    });

    test('creates with secondary emotions and intensity', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'anxious',
        confidence: 0.8,
        allEmotions: {'anxious': 0.8, 'stressed': 0.6, 'tired': 0.55},
        processingTimeMs: 200,
        secondaryEmotions: [
          EmotionScore(emotion: 'stressed', confidence: 0.6),
          EmotionScore(emotion: 'tired', confidence: 0.55),
        ],
        intensity: EmotionIntensity.strong,
      );
      expect(result.secondaryEmotions.length, equals(2));
      expect(result.secondaryEmotions[0].emotion, equals('stressed'));
      expect(result.intensity, equals(EmotionIntensity.strong));
    });

    test('allEmotions maps labels to probabilities', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'stressed',
        confidence: 0.7,
        allEmotions: {'stressed': 0.7, 'anxious': 0.2, 'calm': 0.1},
        processingTimeMs: 200,
      );
      expect(result.allEmotions['stressed'], equals(0.7));
      expect(result.allEmotions.length, equals(3));
    });

    test('copyWith creates new instance with updated fields', () {
      const original = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      final updated = original.copyWith(primaryEmotion: 'happy');
      expect(updated.primaryEmotion, equals('happy'));
      expect(updated.confidence, equals(0.85)); // unchanged
      expect(updated.processingTimeMs, equals(150)); // unchanged
    });

    test('copyWith updates secondary emotions and intensity', () {
      const original = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      final updated = original.copyWith(
        secondaryEmotions: [
          const EmotionScore(emotion: 'content', confidence: 0.6),
        ],
        intensity: EmotionIntensity.strong,
      );
      expect(updated.secondaryEmotions.length, equals(1));
      expect(updated.intensity, equals(EmotionIntensity.strong));
    });

    test('copyWith with no args returns identical values', () {
      const original = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      final copy = original.copyWith();
      expect(copy.primaryEmotion, equals(original.primaryEmotion));
      expect(copy.confidence, equals(original.confidence));
      expect(copy.processingTimeMs, equals(original.processingTimeMs));
    });

    test('toJson produces valid map with new fields', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85, 'content': 0.15},
        processingTimeMs: 150,
        secondaryEmotions: [
          EmotionScore(emotion: 'content', confidence: 0.6),
        ],
        intensity: EmotionIntensity.strong,
      );
      final json = result.toJson();
      expect(json['primaryEmotion'], equals('calm'));
      expect(json['confidence'], equals(0.85));
      expect(json['processingTimeMs'], equals(150));
      expect(json['allEmotions'], isA<Map<String, double>>());
      expect(json['secondaryEmotions'], isA<List>());
      expect((json['secondaryEmotions'] as List).length, equals(1));
      expect(json['intensity'], equals('strong'));
    });

    test('fromJson roundtrip preserves all fields including new ones', () {
      const original = EmotionDetectionResult(
        primaryEmotion: 'anxious',
        confidence: 0.6,
        allEmotions: {'anxious': 0.6, 'stressed': 0.3, 'calm': 0.1},
        processingTimeMs: 180,
        secondaryEmotions: [
          EmotionScore(emotion: 'stressed', confidence: 0.55),
        ],
        intensity: EmotionIntensity.moderate,
      );
      final json = original.toJson();
      final restored = EmotionDetectionResult.fromJson(json);
      expect(restored, equals(original));
    });

    test('fromJson handles missing secondaryEmotions gracefully', () {
      final json = {
        'primaryEmotion': 'calm',
        'confidence': 0.85,
        'allEmotions': {'calm': 0.85},
        'processingTimeMs': 150,
      };
      final result = EmotionDetectionResult.fromJson(json);
      expect(result.secondaryEmotions, isEmpty);
      expect(result.intensity, equals(EmotionIntensity.moderate));
    });

    test('equality compares all fields including new ones', () {
      const a = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        secondaryEmotions: [
          EmotionScore(emotion: 'content', confidence: 0.6),
        ],
        intensity: EmotionIntensity.strong,
      );
      const b = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        secondaryEmotions: [
          EmotionScore(emotion: 'content', confidence: 0.6),
        ],
        intensity: EmotionIntensity.strong,
      );
      expect(a, equals(b));
    });

    test('inequality when secondary emotions differ', () {
      const a = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        secondaryEmotions: [
          EmotionScore(emotion: 'content', confidence: 0.6),
        ],
      );
      const b = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        secondaryEmotions: [],
      );
      expect(a, isNot(equals(b)));
    });

    test('inequality when intensity differs', () {
      const a = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        intensity: EmotionIntensity.strong,
      );
      const b = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        intensity: EmotionIntensity.mild,
      );
      expect(a, isNot(equals(b)));
    });

    test('inequality when fields differ', () {
      const a = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      const b = EmotionDetectionResult(
        primaryEmotion: 'stressed',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      expect(a, isNot(equals(b)));
    });

    test('toString contains key fields', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
        intensity: EmotionIntensity.strong,
      );
      final str = result.toString();
      expect(str, contains('calm'));
      expect(str, contains('0.85'));
      expect(str, contains('strong'));
    });
  });

  group('EmotionIntensity', () {
    test('fromConfidence returns mild for < 0.5', () {
      expect(
          EmotionIntensity.fromConfidence(0.3), EmotionIntensity.mild);
      expect(
          EmotionIntensity.fromConfidence(0.49), EmotionIntensity.mild);
    });

    test('fromConfidence returns moderate for 0.5-0.75', () {
      expect(
          EmotionIntensity.fromConfidence(0.5), EmotionIntensity.moderate);
      expect(
          EmotionIntensity.fromConfidence(0.75), EmotionIntensity.moderate);
      expect(
          EmotionIntensity.fromConfidence(0.6), EmotionIntensity.moderate);
    });

    test('fromConfidence returns strong for > 0.75', () {
      expect(
          EmotionIntensity.fromConfidence(0.76), EmotionIntensity.strong);
      expect(
          EmotionIntensity.fromConfidence(0.9), EmotionIntensity.strong);
      expect(
          EmotionIntensity.fromConfidence(1.0), EmotionIntensity.strong);
    });

    test('fromConfidence boundary at 0.0', () {
      expect(
          EmotionIntensity.fromConfidence(0.0), EmotionIntensity.mild);
    });
  });

  group('EmotionScore', () {
    test('creates with required fields', () {
      const score = EmotionScore(emotion: 'anxious', confidence: 0.65);
      expect(score.emotion, equals('anxious'));
      expect(score.confidence, equals(0.65));
    });

    test('toJson produces valid map', () {
      const score = EmotionScore(emotion: 'tired', confidence: 0.55);
      final json = score.toJson();
      expect(json['emotion'], equals('tired'));
      expect(json['confidence'], equals(0.55));
    });

    test('fromJson roundtrip preserves fields', () {
      const original = EmotionScore(emotion: 'stressed', confidence: 0.7);
      final json = original.toJson();
      final restored = EmotionScore.fromJson(json);
      expect(restored, equals(original));
    });

    test('equality works correctly', () {
      const a = EmotionScore(emotion: 'calm', confidence: 0.8);
      const b = EmotionScore(emotion: 'calm', confidence: 0.8);
      const c = EmotionScore(emotion: 'calm', confidence: 0.5);
      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('toString contains emotion and confidence', () {
      const score = EmotionScore(emotion: 'anxious', confidence: 0.65);
      final str = score.toString();
      expect(str, contains('anxious'));
      expect(str, contains('0.65'));
    });
  });
}
