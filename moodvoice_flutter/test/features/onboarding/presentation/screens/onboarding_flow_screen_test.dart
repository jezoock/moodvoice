import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/onboarding_flow_screen.dart';

void main() {
  group('OnboardingFlowScreen', () {
    Widget buildTestWidget({VoidCallback? onComplete}) {
      return ProviderScope(
        child: MaterialApp(
          home: OnboardingFlowScreen(
            onComplete: onComplete ?? () {},
          ),
        ),
      );
    }

    group('rendering', () {
      testWidgets('displays progress indicator', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Step 1 of 3'), findsOneWidget);
      });

      testWidgets('displays welcome screen initially', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Meet Your Quiet Coach'), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('can navigate to next screen via continue', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Tap continue on welcome screen
        final continueFinder = find.text('Continue');
        await tester.ensureVisible(continueFinder);
        await tester.pumpAndSettle();
        await tester.tap(continueFinder);
        await tester.pumpAndSettle();

        // Should now be on voice explanation screen
        expect(find.text('How It Works'), findsOneWidget);
        expect(find.text('Step 2 of 3'), findsOneWidget);
      });

      testWidgets('can navigate back from second screen', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Navigate to second screen
        final continueFinder = find.text('Continue');
        await tester.ensureVisible(continueFinder);
        await tester.pumpAndSettle();
        await tester.tap(continueFinder);
        await tester.pumpAndSettle();

        // Tap back
        final backFinder = find.text('Back');
        await tester.ensureVisible(backFinder);
        await tester.pumpAndSettle();
        await tester.tap(backFinder);
        await tester.pumpAndSettle();

        // Should be back on welcome screen
        expect(find.text('Meet Your Quiet Coach'), findsOneWidget);
        expect(find.text('Step 1 of 3'), findsOneWidget);
      });

      testWidgets('calls onComplete after final screen', (tester) async {
        var completeCount = 0;
        await tester.pumpWidget(
          buildTestWidget(
            onComplete: () => completeCount++,
          ),
        );
        await tester.pumpAndSettle();

        // Navigate through all screens
        // Screen 1 -> 2
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Screen 2 -> 3
        final continue2 = find.text('Continue');
        await tester.ensureVisible(continue2);
        await tester.pumpAndSettle();
        await tester.tap(continue2);
        await tester.pumpAndSettle();

        // Screen 3 -> Complete
        final continue3 = find.text('Continue');
        await tester.ensureVisible(continue3);
        await tester.pumpAndSettle();
        await tester.tap(continue3);
        await tester.pumpAndSettle();

        expect(completeCount, equals(1));
      });
    });

    group('progress indicator', () {
      testWidgets('updates as user progresses', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Step 1 of 3'), findsOneWidget);

        // Navigate to second screen
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Step 2 of 3'), findsOneWidget);

        // Navigate to third screen
        final continue2 = find.text('Continue');
        await tester.ensureVisible(continue2);
        await tester.pumpAndSettle();
        await tester.tap(continue2);
        await tester.pumpAndSettle();

        expect(find.text('Step 3 of 3'), findsOneWidget);
      });
    });
  });
}
