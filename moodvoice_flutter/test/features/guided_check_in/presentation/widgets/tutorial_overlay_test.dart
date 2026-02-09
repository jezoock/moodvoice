import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/tutorial_overlay.dart';

void main() {
  Widget buildTestWidget({
    VoidCallback? onDismiss,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            const Center(child: Text('Background content')),
            TutorialOverlay(
              onDismiss: onDismiss ?? () {},
            ),
          ],
        ),
      ),
    );
  }

  group('TutorialOverlay', () {
    group('rendering', () {
      testWidgets('displays first step on initial render', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(find.text('Speak naturally about how you feel'), findsOneWidget);
      });

      testWidgets('displays step indicator', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(find.text('Step 1 of 3'), findsOneWidget);
      });

      testWidgets('shows Got it button on first step', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(find.text('Got it'), findsOneWidget);
      });

      testWidgets('has semi-transparent dark overlay', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Overlay should have a dark background with opacity
        final container = tester.widget<Container>(
          find.byKey(const Key('tutorial_overlay_background')),
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.color!.opacity, lessThan(1.0));
        expect(decoration.color!.opacity, greaterThan(0.5));
      });

      testWidgets('shows instruction card with surface background',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(
          find.byKey(const Key('tutorial_instruction_card')),
          findsOneWidget,
        );
      });
    });

    group('step navigation', () {
      testWidgets('advances to step 2 when Got it is tapped', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        expect(find.text("We're listening..."), findsOneWidget);
        expect(find.text('Step 2 of 3'), findsOneWidget);
      });

      testWidgets('shows Next button on step 2', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Advance to step 2
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        expect(find.text('Next'), findsOneWidget);
      });

      testWidgets('advances to step 3 when Next is tapped', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Advance to step 2
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        // Advance to step 3
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Your results'), findsOneWidget);
        expect(find.text('Step 3 of 3'), findsOneWidget);
      });

      testWidgets('shows Start button on final step', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Advance to step 2
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        // Advance to step 3
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Start'), findsOneWidget);
      });

      testWidgets('calls onDismiss when Start is tapped on final step',
          (tester) async {
        var dismissed = false;
        await tester.pumpWidget(
          buildTestWidget(
            onDismiss: () => dismissed = true,
          ),
        );
        await tester.pump();

        // Advance through all steps
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start'));

        expect(dismissed, isTrue);
      });
    });

    group('step content', () {
      testWidgets('step 1 has description text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(
          find.textContaining('no right or wrong'),
          findsOneWidget,
        );
      });

      testWidgets('step 2 has description about voice analysis',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('voice patterns'),
          findsOneWidget,
        );
      });

      testWidgets('step 3 has description about readiness score',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Readiness Score'),
          findsOneWidget,
        );
      });
    });

    group('accessibility', () {
      testWidgets('step text has semantic label', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(
          find.bySemanticsLabel(RegExp('Step 1 of 3')),
          findsOneWidget,
        );
      });

      testWidgets('action button meets minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        final button = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Got it'),
        );
        final style = button.style;
        final minSize = style?.minimumSize?.resolve({});
        expect(minSize?.height, greaterThanOrEqualTo(48));
      });
    });
  });
}
