import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/presentation/widgets/crisis_hotlines_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CrisisHotlinesCard', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    Widget buildTestWidget({bool initiallyExpanded = false}) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CrisisHotlinesCard(initiallyExpanded: initiallyExpanded),
            ),
          ),
        ),
      );
    }

    group('collapsed state', () {
      testWidgets('displays crisis resources header', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Crisis Resources'), findsOneWidget);
      });

      testWidgets('displays expand icon when collapsed', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.expand_more), findsOneWidget);
      });

      testWidgets('hotlines are not visible when collapsed', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('988'), findsNothing);
        expect(find.text('741741'), findsNothing);
      });

      testWidgets('has tappable header to expand', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Find the header area and tap it
        await tester.tap(find.text('Crisis Resources'));
        await tester.pumpAndSettle();

        // After tap, should be expanded
        expect(find.text('988'), findsOneWidget);
      });
    });

    group('expanded state', () {
      testWidgets('displays hotline names when expanded', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        expect(find.textContaining('National Suicide'), findsOneWidget);
        expect(find.textContaining('Crisis Text Line'), findsOneWidget);
      });

      testWidgets('displays phone numbers when expanded', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        expect(find.text('988'), findsOneWidget);
        expect(find.textContaining('741741'), findsOneWidget);
      });

      testWidgets('displays hotline descriptions', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        expect(find.textContaining('confidential'), findsOneWidget);
      });

      testWidgets('displays collapse icon when expanded', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.expand_less), findsOneWidget);
      });

      testWidgets('phone icon for call lines', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.phone), findsWidgets);
      });

      testWidgets('SMS icon for text lines', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.sms), findsOneWidget);
      });
    });

    group('toggle behavior', () {
      testWidgets('expands when collapsed and header tapped', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Initially collapsed
        expect(find.text('988'), findsNothing);

        // Tap to expand
        await tester.tap(find.text('Crisis Resources'));
        await tester.pumpAndSettle();

        // Now expanded
        expect(find.text('988'), findsOneWidget);
      });

      testWidgets('collapses when expanded and header tapped', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        // Initially expanded
        expect(find.text('988'), findsOneWidget);

        // Tap to collapse
        await tester.tap(find.text('Crisis Resources'));
        await tester.pumpAndSettle();

        // Now collapsed
        expect(find.text('988'), findsNothing);
      });
    });

    group('accessibility (AC #5)', () {
      testWidgets('has semantic label for expansion state', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // The expansion tile should have accessibility semantics
        expect(
          find.bySemanticsLabel(RegExp('Crisis Resources')),
          findsWidgets,
        );
      });

      testWidgets('phone numbers have tap semantic action', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        // Each phone number should be tappable
        final phoneButton = find.widgetWithText(InkWell, '988');
        expect(phoneButton, findsOneWidget);
      });

      testWidgets('touch targets are at least 48dp', (tester) async {
        await tester.pumpWidget(buildTestWidget(initiallyExpanded: true));
        await tester.pumpAndSettle();

        // Find all phone number buttons
        final finder = find.ancestor(
          of: find.text('988'),
          matching: find.byType(InkWell),
        );

        if (finder.evaluate().isNotEmpty) {
          final size = tester.getSize(finder.first);
          expect(size.height, greaterThanOrEqualTo(48.0));
        }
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

        // Should render without animations
        expect(find.text('Crisis Resources'), findsOneWidget);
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
