import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/voice_analysis_explanation_screen.dart';

void main() {
  group('VoiceAnalysisExplanationScreen', () {
    Widget buildTestWidget({
      VoidCallback? onBack,
      VoidCallback? onContinue,
    }) {
      return ProviderScope(
        child: MaterialApp(
          home: VoiceAnalysisExplanationScreen(
            onBack: onBack ?? () {},
            onContinue: onContinue ?? () {},
          ),
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title "How It Works"', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('How It Works'), findsOneWidget);
      });

      testWidgets('displays section "Your Voice Tells a Story"',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Your Voice Tells a Story'), findsOneWidget);
      });

      testWidgets('displays voice explanation text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text(
            "Your voice naturally reveals how you're feeling - the tone, pace, and energy behind your words.",
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays section "Just Talk Naturally"', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Just Talk Naturally'), findsOneWidget);
      });

      testWidgets('displays no structured questions text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text('No structured questions. No mood logging.'),
          findsOneWidget,
        );
      });

      testWidgets('displays example about detecting tiredness', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.textContaining('When you say "I\'m fine"'),
          findsOneWidget,
        );
      });

      testWidgets('displays back button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Back'), findsOneWidget);
      });

      testWidgets('displays continue button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Continue'), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('back button calls onBack callback', (tester) async {
        var callCount = 0;
        await tester.pumpWidget(
          buildTestWidget(
            onBack: () => callCount++,
          ),
        );

        final backFinder = find.text('Back');
        await tester.ensureVisible(backFinder);
        await tester.pumpAndSettle();
        await tester.tap(backFinder);
        await tester.pumpAndSettle();

        expect(callCount, equals(1));
      });

      testWidgets('continue button calls onContinue callback', (tester) async {
        var callCount = 0;
        await tester.pumpWidget(
          buildTestWidget(
            onContinue: () => callCount++,
          ),
        );

        final continueFinder = find.text('Continue');
        await tester.ensureVisible(continueFinder);
        await tester.pumpAndSettle();
        await tester.tap(continueFinder);
        await tester.pumpAndSettle();

        expect(callCount, equals(1));
      });
    });

    group('accessibility', () {
      testWidgets('title has semantic header', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final semanticsFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && (widget.properties.header ?? false),
        );
        expect(semanticsFinder, findsWidgets);
      });

      testWidgets('navigation buttons have minimum touch targets',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Back button
        final backFinder = find.widgetWithText(TextButton, 'Back');
        await tester.ensureVisible(backFinder);
        await tester.pumpAndSettle();
        final backBox = tester.renderObject(backFinder) as RenderBox;
        expect(backBox.size.height, greaterThanOrEqualTo(48));

        // Continue button
        final continueFinder = find.widgetWithText(ElevatedButton, 'Continue');
        await tester.ensureVisible(continueFinder);
        await tester.pumpAndSettle();
        final continueBox = tester.renderObject(continueFinder) as RenderBox;
        expect(continueBox.size.height, greaterThanOrEqualTo(48));
      });
    });

    group('plain language', () {
      testWidgets('does not use technical jargon', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Should NOT find technical terms
        expect(find.textContaining('SER'), findsNothing);
        expect(find.textContaining('Speech Emotion Recognition'), findsNothing);
        expect(find.textContaining('acoustic features'), findsNothing);
        expect(find.textContaining('neural network'), findsNothing);
        expect(find.textContaining('machine learning'), findsNothing);
      });
    });
  });
}
