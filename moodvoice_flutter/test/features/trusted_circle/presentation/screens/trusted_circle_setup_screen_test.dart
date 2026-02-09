import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:moodvoice_flutter/features/trusted_circle/presentation/screens/trusted_circle_setup_screen.dart';

import '../../../../test_helpers/test_providers.dart';

void main() {
  group('TrustedCircleSetupScreen', () {
    late bool onBackCalled;
    late bool onCompleteCalled;
    late bool onSkipCalled;
    late List<TrustedContact>? completedContacts;
    late TestProviderScopeBuilder scopeBuilder;

    setUp(() async {
      onBackCalled = false;
      onCompleteCalled = false;
      onSkipCalled = false;
      completedContacts = null;
      scopeBuilder = TestProviderScopeBuilder();
      await scopeBuilder.initialize();
    });

    Widget buildTestWidget() {
      return ProviderScope(
        overrides: scopeBuilder.overrides,
        child: MaterialApp(
          home: TrustedCircleSetupScreen(
            onBack: () => onBackCalled = true,
            onComplete: (contacts) {
              onCompleteCalled = true;
              completedContacts = contacts;
            },
            onSkip: () => onSkipCalled = true,
          ),
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Build Your Safety Net'), findsOneWidget);
      });

      testWidgets('displays intro text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Trusted Circle are people who care about you'),
          findsOneWidget,
        );
      });

      testWidgets('displays control explanation', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('You choose:'), findsOneWidget);
        expect(find.textContaining('Who they are'), findsOneWidget);
        expect(find.textContaining('When they'), findsOneWidget);
        expect(find.textContaining('How much control'), findsOneWidget);
      });

      testWidgets('displays empty state', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('No contacts yet'), findsOneWidget);
        expect(
          find.textContaining('Adding at least one trusted person'),
          findsOneWidget,
        );
      });

      testWidgets('displays Add a Contact button in empty state', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Add a Contact'), findsOneWidget);
      });

      testWidgets('displays Skip for Now button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // When empty, "Skip for Now" is shown as the main button
        expect(find.text('Skip for Now'), findsOneWidget);
      });

      testWidgets('displays settings reminder', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('always add contacts later in Settings'),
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
      testWidgets('back button calls onBack', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Back button may be off-screen, so ensure it's visible first
        await tester.ensureVisible(find.text('Back'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        expect(onBackCalled, isTrue);
      });

      testWidgets('Add a Contact opens bottom sheet', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Ensure the button is visible before tapping
        await tester.ensureVisible(find.text('Add a Contact'));
        await tester.pumpAndSettle();

        // Tap Add a Contact button
        await tester.tap(find.text('Add a Contact'));
        await tester.pumpAndSettle();

        // Bottom sheet should appear with form fields
        expect(find.text('Name'), findsOneWidget);
        expect(find.text('Phone Number'), findsOneWidget);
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

      testWidgets('has safe area', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(SafeArea), findsOneWidget);
      });

      testWidgets('content is scrollable', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });
    });

    group('layout', () {
      testWidgets('uses correct background color', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, equals(const Color(0xFF121212)));
      });
    });

    group('skip flow', () {
      testWidgets('Skip for Now button triggers skip action', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Ensure Skip button is visible
        await tester.ensureVisible(find.text('Skip for Now'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip for Now'));
        // Use pump with duration instead of pumpAndSettle to avoid timeout
        // The async operation completes but animation may continue
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        // The onSkip callback should be called after the provider completes
        expect(onSkipCalled, isTrue);
        expect(onCompleteCalled, isFalse);
      });
    });
  });
}
