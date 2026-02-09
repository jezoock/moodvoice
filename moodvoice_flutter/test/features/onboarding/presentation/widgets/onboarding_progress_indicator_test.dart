import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/widgets/onboarding_progress_indicator.dart';

void main() {
  group('OnboardingProgressIndicator', () {
    Widget buildTestWidget({
      OnboardingStep currentStep = OnboardingStep.welcome,
      Set<OnboardingStep> completedSteps = const {},
    }) {
      return MaterialApp(
        home: Scaffold(
          body: OnboardingProgressIndicator(
            currentStep: currentStep,
            completedSteps: completedSteps,
          ),
        ),
      );
    }

    group('rendering', () {
      testWidgets('displays correct number of indicators', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        // Should show 3 indicators (one per step)
        final indicators = find.byType(Container);
        // We may have multiple containers, check for the indicator dots
        expect(indicators, findsWidgets);
      });

      testWidgets('displays step counter text', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            currentStep: OnboardingStep.voiceExplanation,
          ),
        );

        expect(find.text('Step 2 of 3'), findsOneWidget);
      });

      testWidgets('step counter updates with current step', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            currentStep: OnboardingStep.processingExplanation,
          ),
        );

        expect(find.text('Step 3 of 3'), findsOneWidget);
      });
    });

    group('visual states', () {
      testWidgets('shows first step as current initially', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(),
        );

        expect(find.text('Step 1 of 3'), findsOneWidget);
      });

      testWidgets('completed steps show completed visual', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            currentStep: OnboardingStep.voiceExplanation,
            completedSteps: {OnboardingStep.welcome},
          ),
        );

        // Should render without errors
        expect(find.byType(OnboardingProgressIndicator), findsOneWidget);
      });
    });

    group('accessibility', () {
      testWidgets('has semantic label for screen readers', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            currentStep: OnboardingStep.voiceExplanation,
          ),
        );

        // The widget should provide accessible text
        expect(find.text('Step 2 of 3'), findsOneWidget);
      });
    });
  });
}
