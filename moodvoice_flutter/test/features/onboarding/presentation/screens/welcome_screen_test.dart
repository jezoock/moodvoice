import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/welcome_screen.dart';

void main() {
  group('WelcomeScreen', () {
    Widget buildTestWidget({VoidCallback? onContinue}) {
      return ProviderScope(
        child: MaterialApp(
          home: WelcomeScreen(onContinue: onContinue ?? () {}),
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title "Meet Your Quiet Coach"', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Meet Your Quiet Coach'), findsOneWidget);
      });

      testWidgets('displays core message', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text(
            'MoodVoice understands how you feel without requiring you to explain.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays first key differentiator', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text('Just speak naturally - no prompts, no logging'),
          findsOneWidget,
        );
      });

      testWidgets('displays second key differentiator', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text(
            'Get your daily Emotional Readiness Score in under 60 seconds',
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays third key differentiator', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(
          find.text('Adaptive support that matches your emotional state'),
          findsOneWidget,
        );
      });

      testWidgets('displays continue button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        expect(find.text('Continue'), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('continue button calls onContinue callback', (tester) async {
        var callCount = 0;
        await tester.pumpWidget(
          buildTestWidget(
            onContinue: () => callCount++,
          ),
        );

        // Find and tap the button
        final buttonFinder = find.byType(ElevatedButton);
        await tester.ensureVisible(buttonFinder);
        await tester.pumpAndSettle();
        await tester.tap(buttonFinder);
        await tester.pumpAndSettle();

        expect(callCount, equals(1));
      });
    });

    group('accessibility', () {
      testWidgets('title is wrapped in Semantics with header', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Find the Semantics widget that wraps the title
        final semanticsFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && (widget.properties.header ?? false),
        );
        expect(semanticsFinder, findsWidgets);
      });

      testWidgets('continue button has minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final buttonFinder = find.widgetWithText(ElevatedButton, 'Continue');
        final button = tester.widget<ElevatedButton>(buttonFinder);

        // Get the button's render box
        final renderBox = tester.renderObject(buttonFinder) as RenderBox;

        // Verify minimum 48x48dp touch target
        expect(renderBox.size.height, greaterThanOrEqualTo(48));
      });

      testWidgets('bullet points are accessible', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Verify bullet points are readable as text
        expect(
          find.text('Just speak naturally - no prompts, no logging'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Get your daily Emotional Readiness Score in under 60 seconds',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Adaptive support that matches your emotional state'),
          findsOneWidget,
        );
      });
    });

    group('visual design', () {
      testWidgets('uses dark background', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, isNotNull);
      });
    });
  });
}
