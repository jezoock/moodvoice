import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

void main() {
  Widget buildTestWidget({
    required int score,
    required String emotionDetected,
    required String coachResponse,
    List<String> secondaryEmotions = const [],
    String intensity = 'moderate',
    double confidence = 0.7,
  }) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: ReadinessScoreDisplay(
            score: score,
            emotionDetected: emotionDetected,
            coachResponse: coachResponse,
            secondaryEmotions: secondaryEmotions,
            intensity: intensity,
            confidence: confidence,
          ),
        ),
      ),
    );
  }

  group('ReadinessScoreDisplay', () {
    group('score rendering', () {
      testWidgets('displays the score number prominently', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: 'You seem grounded today.',
          ),
        );

        expect(find.text('7'), findsOneWidget);
      });

      testWidgets('displays score label for high score', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 8,
            emotionDetected: 'energized',
            coachResponse: 'Great energy today.',
          ),
        );

        // Score 8 → "Feeling Good"
        expect(find.text('Feeling Good'), findsOneWidget);
      });

      testWidgets('displays score label for mid score', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 5,
            emotionDetected: 'mixed',
            coachResponse: 'Mixed feelings today.',
          ),
        );

        // Score 5 → "Okay"
        expect(find.text('Okay'), findsOneWidget);
      });

      testWidgets('displays score label for low score', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 2,
            emotionDetected: 'sad',
            coachResponse: 'I hear heaviness.',
          ),
        );

        // Score 2 → "Struggling"
        expect(find.text('Struggling'), findsOneWidget);
      });

      testWidgets('displays "out of 10" indicator', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 6,
            emotionDetected: 'focused',
            coachResponse: 'Good focus.',
          ),
        );

        expect(find.text('/ 10'), findsOneWidget);
      });
    });

    group('coach response', () {
      testWidgets('displays coach response text', (tester) async {
        const response = "I'm hearing a steady energy in your voice today.";
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: response,
          ),
        );

        expect(find.text(response), findsOneWidget);
      });

      testWidgets('shows "I\'m hearing..." prefix label', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: 'You seem grounded today.',
          ),
        );

        expect(find.textContaining('Your quiet coach'), findsOneWidget);
      });
    });

    group('tone-based styling', () {
      testWidgets('uses readinessHigh color for score 7+', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 8,
            emotionDetected: 'calm',
            coachResponse: 'Great energy.',
          ),
        );

        final scoreText = tester.widget<Text>(
          find.text('8'),
        );
        expect(scoreText.style?.color, equals(AppColors.readinessHigh));
      });

      testWidgets('uses readinessMedium color for score 4-6', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 5,
            emotionDetected: 'mixed',
            coachResponse: 'Mixed day.',
          ),
        );

        final scoreText = tester.widget<Text>(
          find.text('5'),
        );
        expect(scoreText.style?.color, equals(AppColors.readinessMedium));
      });

      testWidgets('uses readinessLow color for score 1-3', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 2,
            emotionDetected: 'sad',
            coachResponse: 'Hard day.',
          ),
        );

        final scoreText = tester.widget<Text>(
          find.text('2'),
        );
        expect(scoreText.style?.color, equals(AppColors.readinessLow));
      });
    });

    group('accessibility', () {
      testWidgets('has semantic label for readiness score', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: 'Grounded today.',
          ),
        );

        expect(
          find.bySemanticsLabel('Readiness score: 7 out of 10'),
          findsOneWidget,
        );
      });

      testWidgets('coach response has semantic label', (tester) async {
        const response = 'Your voice sounds calm.';
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: response,
          ),
        );

        expect(
          find.bySemanticsLabel(RegExp('Coach.*$response')),
          findsOneWidget,
        );
      });
    });

    // Story 2.4 — Nuance display
    group('nuance display (Story 2.4)', () {
      testWidgets('shows primary emotion with confidence', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 4,
            emotionDetected: 'anxious',
            coachResponse: 'Some response.',
            confidence: 0.78,
          ),
        );

        expect(
          find.text("I'm hearing anxious energy (78%)"),
          findsOneWidget,
        );
      });

      testWidgets('shows secondary emotions when present', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 4,
            emotionDetected: 'anxious',
            coachResponse: 'Some response.',
            secondaryEmotions: ['stressed', 'tired'],
          ),
        );

        expect(
          find.text('Also sensing: stressed, tired'),
          findsOneWidget,
        );
      });

      testWidgets('hides secondary emotions when empty', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: 'Grounded.',
          ),
        );

        expect(find.textContaining('Also sensing'), findsNothing);
      });

      testWidgets('shows intensity indicator', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 4,
            emotionDetected: 'anxious',
            coachResponse: 'Response.',
            intensity: 'strong',
          ),
        );

        expect(find.text('Strong intensity'), findsOneWidget);
      });

      testWidgets('shows moderate intensity', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 7,
            emotionDetected: 'calm',
            coachResponse: 'Response.',
            intensity: 'moderate',
          ),
        );

        expect(find.text('Moderate intensity'), findsOneWidget);
      });

      testWidgets('shows mild intensity', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 5,
            emotionDetected: 'mixed',
            coachResponse: 'Response.',
            intensity: 'mild',
          ),
        );

        expect(find.text('Mild intensity'), findsOneWidget);
      });

      testWidgets('has accessible semantic label for primary emotion',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 4,
            emotionDetected: 'anxious',
            coachResponse: 'Response.',
            intensity: 'strong',
            confidence: 0.82,
          ),
        );

        expect(
          find.bySemanticsLabel(
            'Strong intensity anxious, 82% confidence',
          ),
          findsOneWidget,
        );
      });

      testWidgets('has accessible semantic label for secondary emotions',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            score: 4,
            emotionDetected: 'anxious',
            coachResponse: 'Response.',
            secondaryEmotions: ['stressed', 'tired'],
          ),
        );

        expect(
          find.bySemanticsLabel('Also sensing: stressed, tired'),
          findsOneWidget,
        );
      });
    });
  });
}
