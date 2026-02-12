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
  }) {
    return MaterialApp(
      home: Scaffold(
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
    );
  }

  group('ReadinessScoreDisplay baseline (Story 2.6)', () {
    group('backward compatibility', () {
      testWidgets('renders without baseline params', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));
        expect(find.text('7'), findsOneWidget);
        expect(find.text('Steady'), findsOneWidget);
        expect(find.text('/ 10'), findsOneWidget);
      });

      testWidgets('does not show baseline text when not provided',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));
        expect(find.textContaining('your usual'), findsNothing);
        expect(find.textContaining('Building'), findsNothing);
      });
    });

    group('baseline comparison display', () {
      testWidgets('shows above baseline text', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 6.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 6',
        ));

        expect(find.text('Higher than your usual 6'), findsOneWidget);
      });

      testWidgets('shows below baseline text', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 4,
          baseline: 6.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 6',
        ));

        expect(find.text('Lower than your usual 6'), findsOneWidget);
      });

      testWidgets('shows at baseline text', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 6,
          baseline: 6.2,
          baselineDirection: BaselineDirection.at,
          baselineDisplayText: 'Right around your usual 6',
        ));

        expect(find.text('Right around your usual 6'), findsOneWidget);
      });

      testWidgets('shows building baseline text for unknown', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 7,
          baselineDirection: BaselineDirection.unknown,
          baselineDisplayText:
              'Your first check-ins are building your baseline',
        ));

        expect(
          find.text('Your first check-ins are building your baseline'),
          findsOneWidget,
        );
      });
    });

    group('direction indicators', () {
      testWidgets('shows up arrow for above direction', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 6.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 6',
        ));

        expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
      });

      testWidgets('shows down arrow for below direction', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 4,
          baseline: 6.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 6',
        ));

        expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
      });

      testWidgets('shows neutral dot for at direction', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 6,
          baseline: 6.2,
          baselineDirection: BaselineDirection.at,
          baselineDisplayText: 'Right around your usual 6',
        ));

        // No arrows for "at" direction
        expect(find.byIcon(Icons.arrow_upward), findsNothing);
        expect(find.byIcon(Icons.arrow_downward), findsNothing);
      });

      testWidgets('up arrow uses green color', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 6.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 6',
        ));

        final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_upward));
        expect(icon.color, equals(AppColors.readinessHigh));
      });

      testWidgets('down arrow uses red color', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 4,
          baseline: 6.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 6',
        ));

        final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_downward));
        expect(icon.color, equals(AppColors.readinessLow));
      });
    });

    group('score circle', () {
      testWidgets('renders 180x180 circle container', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        expect(container, isNotNull);
      });

      testWidgets('circle has neuromorphic card background', (tester) async {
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
        expect(decoration.color, equals(AppColors.backgroundCard));
        expect(decoration.shape, BoxShape.circle);
      });

      testWidgets('circle has box shadows for neuromorphic depth',
          (tester) async {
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
        expect(decoration.boxShadow, isNotNull);
        expect(decoration.boxShadow!.length, greaterThanOrEqualTo(3));
      });
    });

    group('accessibility', () {
      testWidgets('semantic label includes baseline text when provided',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 8,
          baseline: 6.0,
          baselineDirection: BaselineDirection.above,
          baselineDisplayText: 'Higher than your usual 6',
        ));

        expect(
          find.bySemanticsLabel(
            'Readiness score: 8 out of 10, Higher than your usual 6',
          ),
          findsOneWidget,
        );
      });

      testWidgets('semantic label omits baseline when not provided',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 7));

        expect(
          find.bySemanticsLabel('Readiness score: 7 out of 10'),
          findsOneWidget,
        );
      });

      testWidgets('baseline text has its own semantics', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          score: 4,
          baseline: 6.0,
          baselineDirection: BaselineDirection.below,
          baselineDisplayText: 'Lower than your usual 6',
        ));

        expect(
          find.bySemanticsLabel('Lower than your usual 6'),
          findsOneWidget,
        );
      });
    });

    group('adaptive visual intensity', () {
      testWidgets('high score has standard glow opacity', (tester) async {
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
        // Score-colored glow shadow (3rd shadow)
        final glowShadow = decoration.boxShadow![2];
        // High score (8) = standard tone = 0.3 opacity
        expect(glowShadow.color.opacity, closeTo(0.3, 0.01));
      });

      testWidgets('mid score has neutral glow opacity', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 4));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final glowShadow = decoration.boxShadow![2];
        expect(glowShadow.color.opacity, closeTo(0.15, 0.01));
      });

      testWidgets('low score has clinical glow opacity', (tester) async {
        await tester.pumpWidget(buildTestWidget(score: 1));

        final container = tester.widget<Container>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final glowShadow = decoration.boxShadow![2];
        expect(glowShadow.color.opacity, closeTo(0.08, 0.01));
      });
    });
  });
}
