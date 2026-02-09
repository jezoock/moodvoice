import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/processing_explanation_screen.dart';

void main() {
  group('ProcessingExplanationScreen', () {
    Widget buildTestWidget({
      VoidCallback? onBack,
      VoidCallback? onContinue,
    }) {
      return ProviderScope(
        child: MaterialApp(
          home: ProcessingExplanationScreen(
            onBack: onBack ?? () {},
            onContinue: onContinue ?? () {},
          ),
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title "Your Privacy, Your Choice"', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Your Privacy, Your Choice'), findsOneWidget);
      });

      testWidgets('displays intro text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text('You control how your voice is analyzed.'),
          findsOneWidget,
        );
      });

      testWidgets('displays on-device processing option', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('On-Device'), findsOneWidget);
      });

      testWidgets('displays on-device privacy benefit', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Your voice never leaves your phone'), findsOneWidget);
      });

      testWidgets('displays cloud processing option', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Cloud'), findsOneWidget);
      });

      testWidgets('displays cloud accuracy benefit', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('More accurate emotion detection'), findsOneWidget);
      });

      testWidgets('displays cloud privacy assurance', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.textContaining('deleted'),
          findsWidgets,
        );
      });

      testWidgets('displays next step note', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text("You'll choose your preference on the next screen."),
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

    group('comparison display', () {
      testWidgets('shows both processing options side by side', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Both options should be visible
        expect(find.text('On-Device'), findsOneWidget);
        expect(find.text('Cloud'), findsOneWidget);
      });

      testWidgets('presents options without judgment', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Should not contain judgmental language
        expect(find.textContaining('better'), findsNothing);
        expect(find.textContaining('worse'), findsNothing);
        expect(find.textContaining('recommended'), findsNothing);
      });
    });
  });
}
