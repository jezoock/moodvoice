import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/data/emotion_mapping.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/coach_response_card.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

void main() {
  const emotions = [
    'energized', 'content', 'calm', 'focused', 'mixed',
    'tired', 'anxious', 'stressed', 'sad', 'overwhelmed',
  ];

  const tones = ['standard', 'neutral', 'clinical'];

  Widget buildScoreDisplay({
    required int score,
    required String emotion,
    required String response,
    ToneThemeData? toneThemeData,
  }) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: ReadinessScoreDisplay(
            score: score,
            emotionDetected: emotion,
            coachResponse: response,
            toneThemeData: toneThemeData,
          ),
        ),
      ),
    );
  }

  Widget buildCoachCard({
    required String response,
    required String toneLevel,
    ToneThemeData? toneThemeData,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CoachResponseCard(
            response: response,
            toneLevel: toneLevel,
            toneThemeData: toneThemeData,
          ),
        ),
      ),
    );
  }

  group('Tone accessibility & edge cases (Story 2.7, Task 7)', () {
    group('tone boundary behavior', () {
      test('score 6 (Standard/Neutral boundary) is Standard', () {
        final tone = EmotionMapping.scoreToToneLevel(6);
        expect(tone, equals('standard'));
      });

      test('score 5 is Neutral', () {
        final tone = EmotionMapping.scoreToToneLevel(5);
        expect(tone, equals('neutral'));
      });

      test('score 3 (Neutral/Clinical boundary) is Neutral', () {
        final tone = EmotionMapping.scoreToToneLevel(3);
        expect(tone, equals('neutral'));
      });

      test('score 2 is Clinical', () {
        final tone = EmotionMapping.scoreToToneLevel(2);
        expect(tone, equals('clinical'));
      });

      test('score 5 → 4 transition: both Neutral', () {
        expect(EmotionMapping.scoreToToneLevel(5), equals('neutral'));
        expect(EmotionMapping.scoreToToneLevel(4), equals('neutral'));
      });

      test('score 6 → 5 transition: Standard → Neutral', () {
        expect(EmotionMapping.scoreToToneLevel(6), equals('standard'));
        expect(EmotionMapping.scoreToToneLevel(5), equals('neutral'));
      });
    });

    group('all 10 emotions × 3 tones produce valid responses', () {
      for (final emotion in emotions) {
        for (final tone in tones) {
          test('$emotion × $tone generates non-empty response', () {
            final response =
                EmotionMapping.generateCoachResponse(emotion, tone);
            expect(response, isNotEmpty);
            expect(response.length, greaterThan(10),
                reason: 'Response should be meaningful, not just a fragment');
          });
        }
      }
    });

    group('screen reader audit', () {
      testWidgets('coach card with standard tone has accessible label',
          (tester) async {
        await tester.pumpWidget(buildCoachCard(
          response: 'Your energy is great.',
          toneLevel: 'standard',
          toneThemeData: ToneThemeData.standard(),
        ));

        expect(
          find.bySemanticsLabel(RegExp(r'Coach insight at standard tone')),
          findsOneWidget,
        );
      });

      testWidgets('coach card with clinical tone has accessible label',
          (tester) async {
        await tester.pumpWidget(buildCoachCard(
          response: 'Take it slow.',
          toneLevel: 'clinical',
          toneThemeData: ToneThemeData.clinical(),
        ));

        expect(
          find.bySemanticsLabel(RegExp(r'Coach insight at clinical tone')),
          findsOneWidget,
        );
      });

      testWidgets('encouragement phrase is announced', (tester) async {
        await tester.pumpWidget(buildCoachCard(
          response: 'Response text.',
          toneLevel: 'neutral',
          toneThemeData: ToneThemeData.neutral(),
        ));

        // Encouragement text should be visible
        expect(find.text("It's okay to feel this way"), findsOneWidget);
      });
    });

    group('backward compatibility verification', () {
      testWidgets('ReadinessScoreDisplay without toneThemeData renders',
          (tester) async {
        await tester.pumpWidget(buildScoreDisplay(
          score: 7,
          emotion: 'calm',
          response: 'Some response.',
        ));

        expect(find.text('7'), findsOneWidget);
        expect(find.text('Steady'), findsOneWidget);
        // No encouragement footer without toneThemeData
        expect(find.text("You're doing well"), findsNothing);
      });

      testWidgets('CoachResponseCard without toneThemeData renders',
          (tester) async {
        await tester.pumpWidget(buildCoachCard(
          response: 'Some response.',
          toneLevel: 'standard',
        ));

        expect(find.text('Some response.'), findsOneWidget);
        expect(find.text('Your quiet coach'), findsOneWidget);
      });
    });

    group('responsive rendering', () {
      testWidgets('standard tone at 320px width renders without overflow',
          (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(buildScoreDisplay(
          score: 8,
          emotion: 'content',
          response: "I'm hearing content, settled energy.",
          toneThemeData: ToneThemeData.standard(),
        ));

        // No overflow error
        expect(find.text('8'), findsOneWidget);

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      testWidgets('clinical tone at 480px width renders without overflow',
          (tester) async {
        tester.view.physicalSize = const Size(480, 800);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(buildScoreDisplay(
          score: 1,
          emotion: 'overwhelmed',
          response: "I'm hearing real difficulty right now.",
          toneThemeData: ToneThemeData.clinical(),
        ));

        expect(find.text('1'), findsOneWidget);

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });
  });
}
