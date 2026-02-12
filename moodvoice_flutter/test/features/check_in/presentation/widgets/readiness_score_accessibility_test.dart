import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

void main() {
  Widget buildTestWidget({
    required int score,
    String emotionDetected = 'calm',
    String coachResponse = 'Response text.',
    double? baseline,
    BaselineDirection baselineDirection = BaselineDirection.unknown,
    String? baselineDisplayText,
    double screenWidth = 400,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(screenWidth, 800)),
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SingleChildScrollView(
            child: ReadinessScoreDisplay(
              score: score,
              emotionDetected: emotionDetected,
              coachResponse: coachResponse,
              baseline: baseline,
              baselineDirection: baselineDirection,
              baselineDisplayText: baselineDisplayText,
            ),
          ),
        ),
      ),
    );
  }

  group('ReadinessScoreDisplay accessibility & edge cases (Story 2.6)', () {
    group('all 10 score values display correctly', () {
      final expectedLabels = {
        1: 'Need Support',
        2: 'Struggling',
        3: 'Low Energy',
        4: 'Mixed',
        5: 'Okay',
        6: 'Okay',
        7: 'Steady',
        8: 'Feeling Good',
        9: 'Energized',
        10: 'Thriving',
      };

      for (final entry in expectedLabels.entries) {
        testWidgets('score ${entry.key} shows "${entry.value}"',
            (tester) async {
          await tester.pumpWidget(buildTestWidget(score: entry.key));
          expect(find.text('${entry.key}'), findsOneWidget);
          expect(find.text(entry.value), findsOneWidget);
        });
      }
    });

    group('neuromorphic score circle rendering', () {
      testWidgets('circle has circular shape', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
      });

      testWidgets('circle has score-colored border', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 8));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final border = decoration.border as Border;
        // Score 8 → readinessHigh with 0.3 opacity
        expect(
          border.top.color,
          equals(AppColors.readinessHigh.withOpacity(0.3)),
        );
      });

      testWidgets('circle has dark shadow (bottom-right)', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final darkShadow = decoration.boxShadow![0];
        expect(darkShadow.color, equals(AppColors.shadowDark));
        expect(darkShadow.offset.dx, greaterThan(0));
        expect(darkShadow.offset.dy, greaterThan(0));
      });

      testWidgets('circle has highlight (top-left)', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final highlightShadow = decoration.boxShadow![1];
        expect(highlightShadow.color, equals(AppColors.highlightSubtle));
        expect(highlightShadow.offset.dx, lessThan(0));
        expect(highlightShadow.offset.dy, lessThan(0));
      });
    });

    group('tone-adaptive glow intensity', () {
      testWidgets('standard tone (score 7) has 0.3 glow', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final glow = decoration.boxShadow![2];
        expect(glow.color.opacity, closeTo(0.3, 0.01));
      });

      testWidgets('standard tone (score 10) has 0.3 glow', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 10));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final glow = decoration.boxShadow![2];
        expect(glow.color.opacity, closeTo(0.3, 0.01));
      });

      testWidgets('neutral tone (score 5) has 0.15 glow', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 5));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final glow = decoration.boxShadow![2];
        expect(glow.color.opacity, closeTo(0.15, 0.01));
      });

      testWidgets('clinical tone (score 2) has 0.08 glow', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 2));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final glow = decoration.boxShadow![2];
        expect(glow.color.opacity, closeTo(0.08, 0.01));
      });
    });

    group('baseline direction transitions', () {
      testWidgets('above shows up arrow', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 5.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 5',
        ));

        expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
        expect(find.byIcon(Icons.arrow_downward), findsNothing);
      });

      testWidgets('at shows neutral dot (no arrows)', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 6,
          baseline: 6.0,
          baselineDirection: BaselineDirection.at,
          baselineDisplayText: 'Right around your usual 6',
        ));

        expect(find.byIcon(Icons.arrow_upward), findsNothing);
        expect(find.byIcon(Icons.arrow_downward), findsNothing);
      });

      testWidgets('below shows down arrow', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 2,
          baseline: 8.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 8',
        ));

        expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
        expect(find.byIcon(Icons.arrow_upward), findsNothing);
      });
    });

    group('edge cases', () {
      testWidgets('large delta does not break layout (score 1, baseline 10)',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 1,
          baseline: 10.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 10',
        ));

        expect(find.text('1'), findsOneWidget);
        expect(find.text('Lower than your usual 10'), findsOneWidget);
        // No overflow
        expect(tester.takeException(), isNull);
      });

      testWidgets('score 10 with high baseline renders correctly',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 10,
          baseline: 9.5,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 10',
        ));

        expect(find.text('10'), findsOneWidget);
        expect(find.text('Thriving'), findsOneWidget);
      });

      testWidgets('renders on compact screen (320px)', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 7,
          screenWidth: 320,
        ));

        // Should still render without overflow
        expect(find.text('7'), findsOneWidget);
        expect(find.text('/ 10'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('renders on large screen (480px)', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 7,
          screenWidth: 480,
        ));

        expect(find.text('7'), findsOneWidget);
        expect(find.text('/ 10'), findsOneWidget);
      });
    });

    group('full accessibility audit', () {
      testWidgets('score has semantics label', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        expect(
          find.bySemanticsLabel('Readiness score: 7 out of 10'),
          findsOneWidget,
        );
      });

      testWidgets('score semantics includes baseline when present',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 4,
          baseline: 6.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 6',
        ));

        expect(
          find.bySemanticsLabel(
            'Readiness score: 4 out of 10, Lower than your usual 6',
          ),
          findsOneWidget,
        );
      });

      testWidgets('emotion line has semantics', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 7,
          emotionDetected: 'calm',
        ));

        expect(
          find.bySemanticsLabel(
            'Moderate intensity calm, 70% confidence',
          ),
          findsOneWidget,
        );
      });

      testWidgets('baseline text has its own semantics node', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 6.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 6',
        ));

        expect(
          find.bySemanticsLabel('Higher than your usual 6'),
          findsOneWidget,
        );
      });

      testWidgets('color is not the only indicator (arrows + text)',
          (tester) async {
        // Above: green arrow + text
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 5.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 5',
        ));

        // Has both the icon (non-color indicator) and text
        expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
        expect(find.text('Higher than your usual 5'), findsOneWidget);
      });
    });
  });
}
