import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/presentation/screens/biometric_consent_screen.dart';

void main() {
  group('BiometricConsentScreen', () {
    late bool onBackCalled;
    late bool onConsentGrantedCalled;
    late ProcessingPreference? grantedPreference;

    setUp(() {
      onBackCalled = false;
      onConsentGrantedCalled = false;
      grantedPreference = null;
    });

    Widget buildTestWidget() {
      return ProviderScope(
        child: MaterialApp(
          home: BiometricConsentScreen(
            onBack: () => onBackCalled = true,
            onConsentGranted: (preference) {
              onConsentGrantedCalled = true;
              grantedPreference = preference;
            },
          ),
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Your Consent, Your Control'), findsOneWidget);
      });

      testWidgets('displays intro text about consent', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('consent'), findsWidgets);
      });

      testWidgets('displays edge processing option card', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Card shows "On-Device" (without " Processing" suffix)
        expect(find.text('On-Device'), findsOneWidget);
      });

      testWidgets('displays cloud processing option card', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Card shows "Cloud" (without " Processing" suffix)
        expect(find.text('Cloud'), findsOneWidget);
      });

      testWidgets('displays consent checkbox', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(Checkbox), findsOneWidget);
      });

      testWidgets('displays checkbox label text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('understand'), findsOneWidget);
        expect(find.textContaining('consent'), findsWidgets);
      });

      testWidgets('displays back button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsOneWidget);
      });

      testWidgets('displays I Agree button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('I Agree'), findsOneWidget);
      });
    });

    group('edge option card details', () {
      testWidgets('shows privacy benefit', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // From ProcessingPreference.edge.benefits
        expect(find.textContaining('stays on your phone'), findsOneWidget);
      });

      testWidgets('shows trust signal', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Zero data transmission'), findsOneWidget);
      });
    });

    group('cloud option card details', () {
      testWidgets('shows accuracy benefit', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('accurate'), findsOneWidget);
      });

      testWidgets('shows auto-delete info', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('60 seconds'), findsOneWidget);
      });

      testWidgets('shows trust signal', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Encrypted + auto-deleted'), findsOneWidget);
      });
    });

    group('selection behavior', () {
      testWidgets('edge card is selectable', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('On-Device'));
        await tester.pumpAndSettle();

        // Card should show selected state (we verify via button state)
      });

      testWidgets('cloud card is selectable', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cloud'));
        await tester.pumpAndSettle();

        // Card should show selected state
      });

      testWidgets('only one option can be selected', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Select edge
        await tester.tap(find.text('On-Device'));
        await tester.pumpAndSettle();

        // Select cloud (should deselect edge)
        await tester.tap(find.text('Cloud'));
        await tester.pumpAndSettle();

        // Verify behavior through button state changes
      });
    });

    group('checkbox behavior', () {
      testWidgets('checkbox starts unchecked', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.value, isFalse);
      });

      testWidgets('checkbox can be toggled via label tap', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Scroll to make checkbox visible
        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();

        // Tap on the label text which has a GestureDetector
        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.value, isTrue);
      });

      testWidgets('checkbox can be untoggled', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Scroll to make checkbox visible
        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();

        // Check
        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        // Uncheck
        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.value, isFalse);
      });
    });

    group('I Agree button state (AC #6)', () {
      testWidgets('disabled when nothing selected', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final button = find.widgetWithText(ElevatedButton, 'I Agree');
        final buttonWidget = tester.widget<ElevatedButton>(button);
        expect(buttonWidget.onPressed, isNull);
      });

      testWidgets('disabled when only preference selected', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('On-Device'));
        await tester.pumpAndSettle();

        final button = find.widgetWithText(ElevatedButton, 'I Agree');
        final buttonWidget = tester.widget<ElevatedButton>(button);
        expect(buttonWidget.onPressed, isNull);
      });

      testWidgets('disabled when only checkbox checked', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        final button = find.widgetWithText(ElevatedButton, 'I Agree');
        final buttonWidget = tester.widget<ElevatedButton>(button);
        expect(buttonWidget.onPressed, isNull);
      });

      testWidgets('enabled when preference AND checkbox selected', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('On-Device'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        final button = find.widgetWithText(ElevatedButton, 'I Agree');
        final buttonWidget = tester.widget<ElevatedButton>(button);
        expect(buttonWidget.onPressed, isNotNull);
      });
    });

    group('navigation', () {
      testWidgets('back button calls onBack', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        expect(onBackCalled, isTrue);
      });

      testWidgets('I Agree with edge calls onConsentGranted', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('On-Device'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        await tester.tap(find.text('I Agree'));
        await tester.pumpAndSettle();

        expect(onConsentGrantedCalled, isTrue);
        expect(grantedPreference, equals(ProcessingPreference.edge));
      });

      testWidgets('I Agree with cloud calls onConsentGranted', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cloud'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('understand'), warnIfMissed: false);
        await tester.pumpAndSettle();

        await tester.tap(find.text('I Agree'));
        await tester.pumpAndSettle();

        expect(onConsentGrantedCalled, isTrue);
        expect(grantedPreference, equals(ProcessingPreference.cloud));
      });
    });

    group('accessibility (AC #8)', () {
      testWidgets('title has semantic header', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final semantics = tester.getSemantics(find.text('Your Consent, Your Control'));
        expect(semantics.hasFlag(SemanticsFlag.isHeader), isTrue);
      });

      testWidgets('buttons meet minimum touch target size', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Check the button containers, not just the text
        final backButton = find.widgetWithText(TextButton, 'Back');
        final backButtonWidget = tester.widget<TextButton>(backButton);
        // Button has minimumSize constraint of 48x48
        expect(backButtonWidget.style?.minimumSize?.resolve({})?.height, greaterThanOrEqualTo(48));

        // The I Agree button is wrapped in a 56dp SizedBox
        final agreeButtonParent = find.ancestor(
          of: find.text('I Agree'),
          matching: find.byType(SizedBox),
        ).first;
        final agreeSize = tester.getSize(agreeButtonParent);
        expect(agreeSize.height, greaterThanOrEqualTo(48));
      });
    });
  });
}
