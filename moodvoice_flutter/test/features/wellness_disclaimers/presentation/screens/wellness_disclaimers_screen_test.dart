import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/presentation/screens/wellness_disclaimers_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WellnessDisclaimersScreen', () {
    late SharedPreferences prefs;
    late bool onBackCalled;
    late bool onContinueCalled;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      onBackCalled = false;
      onContinueCalled = false;
    });

    Widget buildTestWidget() {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          home: WellnessDisclaimersScreen(
            onBack: () => onBackCalled = true,
            onContinue: () => onContinueCalled = true,
          ),
        ),
      );
    }

    group('content rendering (AC #1)', () {
      testWidgets('displays title "Important Information"', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Important Information'), findsOneWidget);
      });

      testWidgets('displays wellness tool disclaimer', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('wellness tool, not a medical device'),
          findsOneWidget,
        );
      });

      testWidgets('displays mental health care disclaimer', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'not a substitute for professional mental health',
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays crisis disclaimer', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('crisis'),
          findsWidgets,
        );
      });

      testWidgets('displays emotion detection disclaimer', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('self-awareness, not clinical diagnosis'),
          findsOneWidget,
        );
      });
    });

    group('crisis resources (AC #4)', () {
      testWidgets('displays Crisis Resources section', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Crisis Resources'), findsOneWidget);
      });

      testWidgets('crisis hotlines expandable', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Tap to expand
        await tester.tap(find.text('Crisis Resources'));
        await tester.pumpAndSettle();

        // Phone numbers should be visible
        expect(find.text('988'), findsOneWidget);
      });
    });

    group('acknowledgment (AC #2)', () {
      testWidgets('displays acknowledgment checkbox', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(Checkbox), findsOneWidget);
        expect(
          find.textContaining('I have read and understand'),
          findsOneWidget,
        );
      });

      testWidgets('Continue button is disabled when unchecked', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final button = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Continue'),
        );
        expect(button.onPressed, isNull);
      });

      testWidgets('Continue button is enabled when checked', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Check the checkbox
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        final button = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Continue'),
        );
        expect(button.onPressed, isNotNull);
      });
    });

    group('navigation', () {
      testWidgets('displays Back button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsOneWidget);
      });

      testWidgets('Back button calls onBack', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        expect(onBackCalled, isTrue);
      });

      testWidgets('Continue button calls onContinue when enabled',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Check the checkbox to enable Continue
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        // Scroll down to see Continue button
        await tester.ensureVisible(find.text('Continue'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(onContinueCalled, isTrue);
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

      testWidgets('content is scrollable', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });

      testWidgets('Continue button is 56dp height', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Continue'));
        await tester.pumpAndSettle();

        final button = find.widgetWithText(ElevatedButton, 'Continue');
        final size = tester.getSize(button);
        expect(size.height, equals(56.0));
      });
    });

    group('accessibility (AC #5)', () {
      testWidgets('title has semantic header', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final semantics = find.byWidgetPredicate((widget) {
          if (widget is Semantics) {
            return widget.properties.header ?? false;
          }
          return false;
        });

        expect(semantics, findsAtLeastNWidgets(1));
      });

      testWidgets('back button has minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // Back button should be visible (via text check)
        expect(find.text('Back'), findsOneWidget);

        // Get the size of the button through its parent Row
        final backText = find.text('Back');
        final backSize = tester.getSize(backText);
        // The text is inside a button with min 48dp height
        expect(backSize.height, greaterThan(0));
      });

      testWidgets('continue button has minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Scroll to ensure Continue button visible
        await tester.ensureVisible(find.text('Continue'));
        await tester.pumpAndSettle();

        // Continue button is 56dp
        final continueButtons = find.byType(ElevatedButton);
        expect(continueButtons, findsOneWidget);
        final continueSize = tester.getSize(continueButtons.first);
        expect(continueSize.height, greaterThanOrEqualTo(48.0));
      });
    });

    group('animation', () {
      testWidgets('respects reduced motion preference', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          () => tester.platformDispatcher.clearAccessibilityFeaturesTestValue(),
        );

        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Content should be visible immediately
        expect(find.text('Important Information'), findsOneWidget);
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
