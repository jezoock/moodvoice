import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/data/emotion_mapping.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

void main() {
  Widget buildWidget({
    required int score,
    required String emotion,
    required String coachResponse,
    required ToneThemeData toneThemeData,
  }) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: ReadinessScoreDisplay(
            score: score,
            emotionDetected: emotion,
            coachResponse: coachResponse,
            toneThemeData: toneThemeData,
          ),
        ),
      ),
    );
  }

  group('Tone pipeline integration (Story 2.7, Task 6)', () {
    test('full pipeline: emotion → score → tone → theme', () {
      const emotion = 'calm';
      final score = EmotionMapping.emotionToScore(emotion);
      final toneLevel = EmotionMapping.scoreToToneLevel(score);
      final theme = ToneThemeData.fromToneLevel(toneLevel);

      expect(score, equals(7));
      expect(toneLevel, equals('standard'));
      expect(theme.visualIntensity, equals(1.0));
      expect(theme.primaryColor, equals(AppColors.toneStandardPrimary));
    });

    test('full pipeline: sad → score 2 → clinical', () {
      const emotion = 'sad';
      final score = EmotionMapping.emotionToScore(emotion);
      final toneLevel = EmotionMapping.scoreToToneLevel(score);
      final theme = ToneThemeData.fromToneLevel(toneLevel);

      expect(score, equals(2));
      expect(toneLevel, equals('clinical'));
      expect(theme.visualIntensity, equals(0.6));
      expect(theme.primaryColor, equals(AppColors.toneClinicalPrimary));
    });

    test('createResult generates enhanced coach response', () {
      final result = EmotionMapping.createResult(
        emotion: 'anxious',
        processingType: 'edge',
        durationMs: 5000,
        intensity: 'strong',
        secondaryEmotions: ['stressed'],
      );

      expect(result.readinessScore, equals(4));
      expect(result.toneLevel, equals('neutral'));
      expect(result.coachResponse.toLowerCase(), contains("i'm hearing"));
      // Secondary emotion should be referenced
      expect(result.coachResponse.toLowerCase(), contains('stressed'));
    });

    testWidgets('voice check-in renders tone-adapted results',
        (tester) async {
      final result = EmotionMapping.createResult(
        emotion: 'calm',
        processingType: 'edge',
        durationMs: 5000,
      );
      final theme = ToneThemeData.fromToneLevel(result.toneLevel);

      await tester.pumpWidget(buildWidget(
        score: result.readinessScore,
        emotion: result.emotionDetected,
        coachResponse: result.coachResponse,
        toneThemeData: theme,
      ));

      expect(find.text('7'), findsOneWidget);
      expect(find.text('Steady'), findsOneWidget);
      // Coach response should be emotion-specific
      expect(find.textContaining("I'm hearing calm"), findsWidgets);
      // Encouragement footer from standard theme
      await tester.scrollUntilVisible(
        find.text("You're doing well"),
        100,
      );
      expect(find.text("You're doing well"), findsOneWidget);
    });

    testWidgets('guided check-in uses standard tone', (tester) async {
      final theme = ToneThemeData.standard();

      await tester.pumpWidget(buildWidget(
        score: 7,
        emotion: 'calm',
        coachResponse: "I'm hearing calm, steady energy today.",
        toneThemeData: theme,
      ));

      expect(find.text('7'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text("You're doing well"),
        100,
      );
      expect(find.text("You're doing well"), findsOneWidget);
    });

    testWidgets('clinical tone renders with encouragement', (tester) async {
      final result = EmotionMapping.createResult(
        emotion: 'overwhelmed',
        processingType: 'edge',
        durationMs: 5000,
      );
      final theme = ToneThemeData.fromToneLevel(result.toneLevel);

      await tester.pumpWidget(buildWidget(
        score: result.readinessScore,
        emotion: result.emotionDetected,
        coachResponse: result.coachResponse,
        toneThemeData: theme,
      ));

      expect(find.text('1'), findsOneWidget);
      expect(find.text('Need Support'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text("You don't have to face this alone"),
        100,
      );
      expect(
        find.text("You don't have to face this alone"),
        findsOneWidget,
      );
    });

    testWidgets('neutral tone renders correctly', (tester) async {
      final result = EmotionMapping.createResult(
        emotion: 'mixed',
        processingType: 'edge',
        durationMs: 5000,
      );
      final theme = ToneThemeData.fromToneLevel(result.toneLevel);

      await tester.pumpWidget(buildWidget(
        score: result.readinessScore,
        emotion: result.emotionDetected,
        coachResponse: result.coachResponse,
        toneThemeData: theme,
      ));

      expect(find.text('5'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text("It's okay to feel this way"),
        100,
      );
      expect(find.text("It's okay to feel this way"), findsOneWidget);
    });

    test('tone theme from result matches expected tone level', () {
      for (final emotion in [
        'energized', 'content', 'calm', 'focused', // standard
        'mixed', 'tired', 'anxious', 'stressed', // neutral
        'sad', 'overwhelmed', // clinical
      ]) {
        final result = EmotionMapping.createResult(
          emotion: emotion,
          processingType: 'edge',
          durationMs: 5000,
        );
        final theme = ToneThemeData.fromToneLevel(result.toneLevel);
        expect(theme.toneLevel, equals(result.toneLevel),
            reason: '$emotion should produce ${result.toneLevel} theme');
      }
    });
  });
}
