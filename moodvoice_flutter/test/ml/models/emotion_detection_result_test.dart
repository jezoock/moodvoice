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

    test('toJson produces valid map', () {
      const result = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85, 'content': 0.15},
        processingTimeMs: 150,
      );
      final json = result.toJson();
      expect(json['primaryEmotion'], equals('calm'));
      expect(json['confidence'], equals(0.85));
      expect(json['processingTimeMs'], equals(150));
      expect(json['allEmotions'], isA<Map<String, double>>());
    });

    test('fromJson roundtrip preserves all fields', () {
      const original = EmotionDetectionResult(
        primaryEmotion: 'anxious',
        confidence: 0.6,
        allEmotions: {'anxious': 0.6, 'stressed': 0.3, 'calm': 0.1},
        processingTimeMs: 180,
      );
      final json = original.toJson();
      final restored = EmotionDetectionResult.fromJson(json);
      expect(restored.primaryEmotion, equals(original.primaryEmotion));
      expect(restored.confidence, equals(original.confidence));
      expect(restored.processingTimeMs, equals(original.processingTimeMs));
      expect(restored.allEmotions.length, equals(original.allEmotions.length));
    });

    test('equality compares all fields', () {
      const a = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      const b = EmotionDetectionResult(
        primaryEmotion: 'calm',
        confidence: 0.85,
        allEmotions: {'calm': 0.85},
        processingTimeMs: 150,
      );
      expect(a, equals(b));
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
      );
      final str = result.toString();
      expect(str, contains('calm'));
      expect(str, contains('0.85'));
    });
  });
}
