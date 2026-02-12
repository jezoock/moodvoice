import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/emotion_mapping.dart';

void main() {
  group('EmotionMapping', () {
    group('emotionToScore', () {
      test('maps all 10 emotions to expected scores', () {
        expect(EmotionMapping.emotionToScore('energized'), equals(9));
        expect(EmotionMapping.emotionToScore('content'), equals(8));
        expect(EmotionMapping.emotionToScore('calm'), equals(7));
        expect(EmotionMapping.emotionToScore('focused'), equals(7));
        expect(EmotionMapping.emotionToScore('mixed'), equals(5));
        expect(EmotionMapping.emotionToScore('tired'), equals(4));
        expect(EmotionMapping.emotionToScore('anxious'), equals(4));
        expect(EmotionMapping.emotionToScore('stressed'), equals(3));
        expect(EmotionMapping.emotionToScore('sad'), equals(2));
        expect(EmotionMapping.emotionToScore('overwhelmed'), equals(1));
      });

      test('returns 5 for unknown emotion', () {
        expect(EmotionMapping.emotionToScore('unknown'), equals(5));
      });
    });

    group('scoreToToneLevel', () {
      test('returns standard for 6-10', () {
        for (var s = 6; s <= 10; s++) {
          expect(EmotionMapping.scoreToToneLevel(s), equals('standard'));
        }
      });

      test('returns neutral for 3-5', () {
        for (var s = 3; s <= 5; s++) {
          expect(EmotionMapping.scoreToToneLevel(s), equals('neutral'));
        }
      });

      test('returns clinical for 1-2', () {
        for (var s = 1; s <= 2; s++) {
          expect(EmotionMapping.scoreToToneLevel(s), equals('clinical'));
        }
      });
    });

    group('extractSecondaryEmotions', () {
      test('returns emotions with confidence > 0.5 excluding primary', () {
        final allEmotions = {
          'anxious': 0.8,
          'stressed': 0.6,
          'tired': 0.55,
          'calm': 0.2,
          'content': 0.1,
        };
        final result =
            EmotionMapping.extractSecondaryEmotions(allEmotions, 'anxious');
        expect(result, equals(['stressed', 'tired']));
      });

      test('returns empty list when no emotions above 0.5', () {
        final allEmotions = {
          'calm': 0.85,
          'content': 0.3,
          'focused': 0.2,
        };
        final result =
            EmotionMapping.extractSecondaryEmotions(allEmotions, 'calm');
        expect(result, isEmpty);
      });

      test('limits to top 2 secondary emotions', () {
        final allEmotions = {
          'anxious': 0.8,
          'stressed': 0.7,
          'tired': 0.65,
          'sad': 0.55,
          'calm': 0.1,
        };
        final result =
            EmotionMapping.extractSecondaryEmotions(allEmotions, 'anxious');
        expect(result.length, equals(2));
        expect(result, equals(['stressed', 'tired']));
      });

      test('sorts by confidence descending', () {
        final allEmotions = {
          'calm': 0.9,
          'tired': 0.55,
          'stressed': 0.7,
          'content': 0.6,
        };
        final result =
            EmotionMapping.extractSecondaryEmotions(allEmotions, 'calm');
        expect(result[0], equals('stressed'));
        expect(result[1], equals('content'));
      });

      test('excludes primary even if it has highest confidence', () {
        final allEmotions = {
          'calm': 0.9,
          'content': 0.6,
        };
        final result =
            EmotionMapping.extractSecondaryEmotions(allEmotions, 'calm');
        expect(result, isNot(contains('calm')));
        expect(result, contains('content'));
      });

      test('exactly 0.5 is excluded (must be > 0.5)', () {
        final allEmotions = {
          'calm': 0.9,
          'content': 0.5,
        };
        final result =
            EmotionMapping.extractSecondaryEmotions(allEmotions, 'calm');
        expect(result, isEmpty);
      });
    });

    group('calculateIntensity', () {
      test('returns mild for < 0.5', () {
        expect(EmotionMapping.calculateIntensity(0.3), equals('mild'));
        expect(EmotionMapping.calculateIntensity(0.49), equals('mild'));
        expect(EmotionMapping.calculateIntensity(0.0), equals('mild'));
      });

      test('returns moderate for 0.5-0.75', () {
        expect(EmotionMapping.calculateIntensity(0.5), equals('moderate'));
        expect(EmotionMapping.calculateIntensity(0.75), equals('moderate'));
        expect(EmotionMapping.calculateIntensity(0.6), equals('moderate'));
      });

      test('returns strong for > 0.75', () {
        expect(EmotionMapping.calculateIntensity(0.76), equals('strong'));
        expect(EmotionMapping.calculateIntensity(0.9), equals('strong'));
        expect(EmotionMapping.calculateIntensity(1.0), equals('strong'));
      });
    });

    group('createResult', () {
      test('creates result with default nuance fields', () {
        final result = EmotionMapping.createResult(
          emotion: 'calm',
          processingType: 'edge',
          durationMs: 5000,
        );
        expect(result.readinessScore, equals(7));
        expect(result.emotionDetected, equals('calm'));
        expect(result.processingType, equals('edge'));
        expect(result.secondaryEmotions, isEmpty);
        expect(result.intensity, equals('moderate'));
        expect(result.confidence, equals(0.7));
      });

      test('creates result with nuance fields', () {
        final result = EmotionMapping.createResult(
          emotion: 'anxious',
          processingType: 'cloud',
          durationMs: 8000,
          secondaryEmotions: ['stressed', 'tired'],
          intensity: 'strong',
          confidence: 0.82,
        );
        expect(result.secondaryEmotions, equals(['stressed', 'tired']));
        expect(result.intensity, equals('strong'));
        expect(result.confidence, equals(0.82));
      });
    });
  });
}
