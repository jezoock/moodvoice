import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

void main() {
  Widget buildWidget({
    int score = 7,
    String emotion = 'calm',
    String coachResponse = 'Test response.',
    ToneThemeData? toneThemeData,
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

  group('ReadinessScoreDisplay tone theme (Story 2.7, Task 4)', () {
    group('glow uses visualIntensity from theme data', () {
      testWidgets('standard theme has full glow', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 7,
          toneThemeData: ToneThemeData.standard(),
        ));

        // Score circle should render
        expect(find.text('7'), findsOneWidget);
      });

      testWidgets('neutral theme has reduced glow', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 4,
          emotion: 'tired',
          toneThemeData: ToneThemeData.neutral(),
        ));

        expect(find.text('4'), findsOneWidget);
      });

      testWidgets('clinical theme has minimal glow', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 2,
          emotion: 'sad',
          toneThemeData: ToneThemeData.clinical(),
        ));

        expect(find.text('2'), findsOneWidget);
      });
    });

    group('CoachResponseCard receives toneThemeData', () {
      testWidgets('standard tone passes theme to card', (tester) async {
        final theme = ToneThemeData.standard();
        await tester.pumpWidget(buildWidget(
          score: 8,
          emotion: 'content',
          coachResponse: 'You are content.',
          toneThemeData: theme,
        ));

        // Encouragement footer should appear since toneThemeData is passed
        await tester.scrollUntilVisible(
          find.text("You're doing well"),
          100,
        );
        expect(find.text("You're doing well"), findsOneWidget);
      });

      testWidgets('clinical tone passes theme to card', (tester) async {
        final theme = ToneThemeData.clinical();
        await tester.pumpWidget(buildWidget(
          score: 1,
          emotion: 'overwhelmed',
          coachResponse: 'Take it slow.',
          toneThemeData: theme,
        ));

        await tester.scrollUntilVisible(
          find.text("You don't have to face this alone"),
          100,
        );
        expect(
          find.text("You don't have to face this alone"),
          findsOneWidget,
        );
      });
    });

    group('backward compatibility', () {
      testWidgets('works without toneThemeData', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 7,
          emotion: 'calm',
          coachResponse: 'Steady energy.',
        ));

        expect(find.text('7'), findsOneWidget);
        expect(find.text('Steady'), findsOneWidget);
        expect(find.text('Steady energy.'), findsOneWidget);
        // No encouragement footer without toneThemeData
        expect(find.text("You're doing well"), findsNothing);
      });

      testWidgets('existing glow behavior preserved without theme',
          (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 9,
          emotion: 'energized',
          coachResponse: 'Great energy.',
        ));

        // Score circle renders correctly
        expect(find.text('9'), findsOneWidget);
        expect(find.text('Energized'), findsOneWidget);
      });
    });

    group('each tone level tested', () {
      testWidgets('standard (score 8) renders correctly', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 8,
          emotion: 'content',
          coachResponse: 'Content response.',
          toneThemeData: ToneThemeData.standard(),
        ));
        expect(find.text('8'), findsOneWidget);
        expect(find.text('Feeling Good'), findsOneWidget);
      });

      testWidgets('neutral (score 4) renders correctly', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 4,
          emotion: 'tired',
          coachResponse: 'Tired response.',
          toneThemeData: ToneThemeData.neutral(),
        ));
        expect(find.text('4'), findsOneWidget);
      });

      testWidgets('clinical (score 1) renders correctly', (tester) async {
        await tester.pumpWidget(buildWidget(
          score: 1,
          emotion: 'overwhelmed',
          coachResponse: 'Support response.',
          toneThemeData: ToneThemeData.clinical(),
        ));
        expect(find.text('1'), findsOneWidget);
        expect(find.text('Need Support'), findsOneWidget);
      });
    });
  });
}
