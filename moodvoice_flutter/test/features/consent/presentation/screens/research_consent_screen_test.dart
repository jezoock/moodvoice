import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/presentation/screens/research_consent_screen.dart';

void main() {
  group('ResearchConsentScreen', () {
    late bool onBackCalled;
    late bool onChoiceMadeCalled;
    late bool? choiceIsOptedIn;

    setUp(() {
      onBackCalled = false;
      onChoiceMadeCalled = false;
      choiceIsOptedIn = null;
    });

    Widget buildTestWidget() {
      return MaterialApp(
        home: ResearchConsentScreen(
          onBack: () => onBackCalled = true,
          onChoiceMade: ({required bool isOptedIn}) {
            onChoiceMadeCalled = true;
            choiceIsOptedIn = isOptedIn;
          },
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Help Improve Emotion Detection'), findsOneWidget);
      });

      testWidgets('displays privacy reassurance', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('voice stays private'), findsOneWidget);
      });

      testWidgets('displays explanation about contributing', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('anonymized patterns'), findsOneWidget);
      });

      testWidgets('displays what we would use section', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining("What we'd use"), findsOneWidget);
      });

      testWidgets('displays what we NEVER use section', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('What we NEVER use'), findsOneWidget);
      });

      testWidgets('displays emotion detection accuracy data item',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Emotion detection accuracy'),
          findsOneWidget,
        );
      });

      testWidgets('displays usage patterns item', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('Usage patterns'), findsOneWidget);
      });

      testWidgets('displays voice recordings NEVER item', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('voice recordings'), findsOneWidget);
      });

      testWidgets('displays identity NEVER item', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('identity'), findsOneWidget);
      });

      testWidgets('displays personal details NEVER item', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('personal details'), findsOneWidget);
      });

      testWidgets('displays optional/no pressure message', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('completely optional'),
          findsOneWidget,
        );
      });

      testWidgets('displays Yes contribute button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining("Yes, I'll Contribute"), findsOneWidget);
      });

      testWidgets('displays No Thanks button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('No Thanks'), findsOneWidget);
      });

      testWidgets('displays settings reminder', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('change your mind anytime'),
          findsOneWidget,
        );
      });

      testWidgets('displays back button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsOneWidget);
      });
    });

    group('button interactions', () {
      testWidgets('Yes button calls onChoiceMade with isOptedIn true',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining("Yes, I'll Contribute"));
        await tester.pumpAndSettle();

        expect(onChoiceMadeCalled, isTrue);
        expect(choiceIsOptedIn, isTrue);
      });

      testWidgets('No Thanks button calls onChoiceMade with isOptedIn false',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('No Thanks'));
        await tester.pumpAndSettle();

        expect(onChoiceMadeCalled, isTrue);
        expect(choiceIsOptedIn, isFalse);
      });

      testWidgets('Back button calls onBack', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        expect(onBackCalled, isTrue);
      });

      testWidgets('Yes button is enabled by default', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final button = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, "Yes, I'll Contribute"),
        );
        expect(button.onPressed, isNotNull);
      });

      testWidgets('No Thanks button is enabled by default', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final button = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'No Thanks'),
        );
        expect(button.onPressed, isNotNull);
      });
    });

    group('no dark patterns (AC #4)', () {
      testWidgets('both buttons are visible and equally tappable',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Both buttons should be findable
        expect(find.textContaining("Yes, I'll Contribute"), findsOneWidget);
        expect(find.text('No Thanks'), findsOneWidget);

        // Both should be tappable
        await tester.tap(find.text('No Thanks'));
        await tester.pumpAndSettle();
        expect(onChoiceMadeCalled, isTrue);
      });

      testWidgets('No Thanks button has same height as Yes button',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final yesButton =
            find.widgetWithText(ElevatedButton, "Yes, I'll Contribute");
        final noButton = find.widgetWithText(OutlinedButton, 'No Thanks');

        final yesSize = tester.getSize(yesButton);
        final noSize = tester.getSize(noButton);

        // Both buttons should be 56dp height (per Task 2.2)
        expect(yesSize.height, equals(56.0));
        expect(noSize.height, equals(56.0));
      });

      testWidgets('no confirmation dialog when declining', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('No Thanks'));
        await tester.pumpAndSettle();

        // Should immediately call callback, no dialog
        expect(onChoiceMadeCalled, isTrue);
        expect(find.byType(AlertDialog), findsNothing);
      });
    });

    group('accessibility (AC #7)', () {
      testWidgets('title has semantic header', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Find semantics with header: true
        final semantics = find.byWidgetPredicate((widget) {
          if (widget is Semantics) {
            return widget.properties.header ?? false;
          }
          return false;
        });

        expect(semantics, findsAtLeastNWidgets(1));
      });

      testWidgets('both buttons have minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final yesButton =
            find.widgetWithText(ElevatedButton, "Yes, I'll Contribute");
        final noButton = find.widgetWithText(OutlinedButton, 'No Thanks');

        final yesSize = tester.getSize(yesButton);
        final noSize = tester.getSize(noButton);

        // Both should be at least 48dp (NFR30 minimum), we use 56dp
        expect(yesSize.height, greaterThanOrEqualTo(48.0));
        expect(noSize.height, greaterThanOrEqualTo(48.0));
      });

      testWidgets('back button has minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final backButton = find.widgetWithText(TextButton, 'Back');
        final size = tester.getSize(backButton);

        // Should be at least 48dp minimum touch target
        expect(size.height, greaterThanOrEqualTo(48.0));
      });

      testWidgets('content is scrollable', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });
    });

    group('animation', () {
      testWidgets('respects reduced motion preference', (tester) async {
        // Build with reduced motion
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          () => tester.platformDispatcher.clearAccessibilityFeaturesTestValue(),
        );

        await tester.pumpWidget(buildTestWidget());
        // Without pumpAndSettle, animation controller should be at 1.0
        await tester.pump();

        // Content should be visible immediately
        expect(find.text('Help Improve Emotion Detection'), findsOneWidget);
      });

      testWidgets('animations play when not reduced', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 300));

        // Animation should be in progress
        expect(find.text('Help Improve Emotion Detection'), findsOneWidget);
      });
    });

    group('layout', () {
      testWidgets('has safe area', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(SafeArea), findsOneWidget);
      });

      testWidgets('uses correct background color', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, equals(const Color(0xFF121212)));
      });
    });
  });
}

/// Fake accessibility features for testing reduced motion
class FakeAccessibilityFeatures implements AccessibilityFeatures {
  FakeAccessibilityFeatures({this.disableAnimations = false});

  @override
  final bool disableAnimations;

  @override
  bool get accessibleNavigation => false;

  @override
  bool get boldText => false;

  @override
  bool get highContrast => false;

  @override
  bool get invertColors => false;

  @override
  bool get onOffSwitchLabels => false;

  @override
  bool get reduceMotion => disableAnimations;
}
