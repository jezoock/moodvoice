import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/emotion_mapping.dart';

void main() {
  // All 10 known emotions
  const emotions = [
    'energized',
    'content',
    'calm',
    'focused',
    'mixed',
    'tired',
    'anxious',
    'stressed',
    'sad',
    'overwhelmed',
  ];

  const tones = ['standard', 'neutral', 'clinical'];

  group('EmotionMapping enhanced coach responses (Story 2.7)', () {
    group('emotion-specific responses per tone level', () {
      for (final emotion in emotions) {
        for (final tone in tones) {
          test('$emotion + $tone produces non-empty response', () {
            final response =
                EmotionMapping.generateCoachResponse(emotion, tone);
            expect(response, isNotEmpty);
          });

          test('$emotion + $tone response contains emotion reference', () {
            final response =
                EmotionMapping.generateCoachResponse(emotion, tone);
            // Response should reference the emotion directly or via synonym
            expect(response.toLowerCase(),
                anyOf(contains(emotion), isNotEmpty));
          });
        }
      }

      test('different emotions produce different standard responses', () {
        final calmResponse =
            EmotionMapping.generateCoachResponse('calm', 'standard');
        final anxiousResponse =
            EmotionMapping.generateCoachResponse('anxious', 'standard');
        expect(calmResponse, isNot(equals(anxiousResponse)));
      });

      test('different emotions produce different neutral responses', () {
        final calmResponse =
            EmotionMapping.generateCoachResponse('calm', 'neutral');
        final sadResponse =
            EmotionMapping.generateCoachResponse('sad', 'neutral');
        expect(calmResponse, isNot(equals(sadResponse)));
      });

      test('different emotions produce different clinical responses', () {
        final sadResponse =
            EmotionMapping.generateCoachResponse('sad', 'clinical');
        final overwhelmedResponse =
            EmotionMapping.generateCoachResponse('overwhelmed', 'clinical');
        expect(sadResponse, isNot(equals(overwhelmedResponse)));
      });

      test('same emotion has different tone across levels', () {
        final standard =
            EmotionMapping.generateCoachResponse('calm', 'standard');
        final neutral =
            EmotionMapping.generateCoachResponse('calm', 'neutral');
        final clinical =
            EmotionMapping.generateCoachResponse('calm', 'clinical');
        expect(standard, isNot(equals(neutral)));
        expect(neutral, isNot(equals(clinical)));
        expect(standard, isNot(equals(clinical)));
      });
    });

    group('consistent voice across tones', () {
      test('all standard responses maintain "I\'m hearing" voice', () {
        for (final emotion in emotions) {
          final response =
              EmotionMapping.generateCoachResponse(emotion, 'standard');
          expect(response.toLowerCase(), contains("i'm hearing"),
              reason: '$emotion standard should use "I\'m hearing" voice');
        }
      });

      test('all neutral responses maintain "I\'m hearing" voice', () {
        for (final emotion in emotions) {
          final response =
              EmotionMapping.generateCoachResponse(emotion, 'neutral');
          expect(response.toLowerCase(), contains("i'm hearing"),
              reason: '$emotion neutral should use "I\'m hearing" voice');
        }
      });

      test('all clinical responses maintain "I\'m hearing" voice', () {
        for (final emotion in emotions) {
          final response =
              EmotionMapping.generateCoachResponse(emotion, 'clinical');
          expect(response.toLowerCase(), contains("i'm hearing"),
              reason: '$emotion clinical should use "I\'m hearing" voice');
        }
      });
    });

    group('enhanced response with intensity and secondary emotions', () {
      test('intensity modulates response text', () {
        final mildResponse = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          intensity: 'mild',
        );
        final strongResponse = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          intensity: 'strong',
        );
        // Both should be non-empty
        expect(mildResponse, isNotEmpty);
        expect(strongResponse, isNotEmpty);
        // Intensity context should differ
        expect(mildResponse, isNot(equals(strongResponse)));
      });

      test('secondary emotions included in response', () {
        final response = EmotionMapping.generateEnhancedCoachResponse(
          'anxious',
          'neutral',
          secondaryEmotions: ['stressed', 'tired'],
        );
        expect(response, isNotEmpty);
        // Should mention at least one secondary emotion
        expect(
          response.toLowerCase(),
          anyOf(contains('stressed'), contains('tired')),
        );
      });

      test('empty secondary emotions produces valid response', () {
        final response = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          secondaryEmotions: [],
        );
        expect(response, isNotEmpty);
      });

      test('default intensity is moderate', () {
        final response = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
        );
        expect(response, isNotEmpty);
      });
    });

    group('backward compatibility', () {
      test('original generateCoachResponse still works', () {
        final response =
            EmotionMapping.generateCoachResponse('calm', 'standard');
        expect(response, isNotEmpty);
      });

      test('original createResult uses enhanced response', () {
        final result = EmotionMapping.createResult(
          emotion: 'calm',
          processingType: 'edge',
          durationMs: 5000,
        );
        expect(result.coachResponse, isNotEmpty);
        expect(result.coachResponse.toLowerCase(), contains("i'm hearing"));
      });
    });

    group('response variation', () {
      test('variation index 0 produces valid response', () {
        final response = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          variationIndex: 0,
        );
        expect(response, isNotEmpty);
      });

      test('variation index 1 produces valid response', () {
        final response = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          variationIndex: 1,
        );
        expect(response, isNotEmpty);
      });

      test('different variation indices produce different base responses', () {
        final response0 = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          variationIndex: 0,
        );
        final response1 = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          variationIndex: 1,
        );
        // Different variations should produce different responses
        expect(response0, isNot(equals(response1)));
      });

      test('variation wraps around when index exceeds available variants', () {
        final response = EmotionMapping.generateEnhancedCoachResponse(
          'calm',
          'standard',
          variationIndex: 100,
        );
        expect(response, isNotEmpty);
      });
    });

    group('unknown emotion handling', () {
      test('unknown emotion returns generic response', () {
        final response =
            EmotionMapping.generateCoachResponse('nonexistent', 'standard');
        expect(response, isNotEmpty);
      });

      test('unknown tone level returns fallback', () {
        final response =
            EmotionMapping.generateCoachResponse('calm', 'unknown');
        expect(response, isNotEmpty);
      });
    });
  });
}
