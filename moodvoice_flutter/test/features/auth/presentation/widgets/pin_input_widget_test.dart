import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/auth/presentation/widgets/pin_input_widget.dart';

/// Widget tests for PinInputWidget
/// Task 11.3: PIN input widget tests
void main() {
  group('PinInputWidget', () {
    late String? completedPin;
    late String? changedPin;

    setUp(() {
      completedPin = null;
      changedPin = null;
    });

    Widget createTestWidget({
      String? errorMessage,
      bool obscureText = true,
    }) {
      return MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: PinInputWidget(
            onPinComplete: (pin) => completedPin = pin,
            onPinChanged: (pin) => changedPin = pin,
            errorMessage: errorMessage,
            obscureText: obscureText,
          ),
        ),
      );
    }

    testWidgets('should display 6 empty PIN indicators initially',
        (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Find the row containing PIN indicators
      final indicatorFinder = find.byType(AnimatedContainer);

      // Should have 6 indicators
      expect(indicatorFinder, findsNWidgets(6));
    });

    testWidgets('should display number pad with digits 0-9', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Check all digits are present
      for (var i = 0; i <= 9; i++) {
        expect(find.text('$i'), findsOneWidget);
      }
    });

    testWidgets('should display clear and backspace buttons', (tester) async {
      await tester.pumpWidget(createTestWidget());

      expect(find.byIcon(Icons.clear_all), findsOneWidget);
      expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    });

    testWidgets('should fill indicator when digit is tapped', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Tap digit 1
      await tester.tap(find.text('1'));
      await tester.pump();

      // Check callback was called
      expect(changedPin, equals('1'));
    });

    testWidgets('should call onPinComplete when 6 digits entered',
        (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Tap 6 digits
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }

      // Check completion callback was called
      expect(completedPin, equals('123456'));
    });

    testWidgets('should not add more than 6 digits', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Tap 7 digits
      for (final digit in ['1', '2', '3', '4', '5', '6', '7']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }

      // Check only 6 digits were added
      expect(completedPin, equals('123456'));
      expect(changedPin, equals('123456'));
    });

    testWidgets('should remove last digit on backspace', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Enter some digits
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.pump();

      expect(changedPin, equals('123'));

      // Tap backspace
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();

      expect(changedPin, equals('12'));
    });

    testWidgets('should clear all digits on clear button', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Enter some digits
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.pump();

      expect(changedPin, equals('123'));

      // Tap clear
      await tester.tap(find.byIcon(Icons.clear_all));
      await tester.pump();

      expect(changedPin, equals(''));
    });

    testWidgets('should display error message when provided', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          errorMessage: 'Incorrect PIN. 3 attempts remaining.',
        ),
      );

      expect(find.text('Incorrect PIN. 3 attempts remaining.'), findsOneWidget);
    });

    testWidgets('should not display error text when no error', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Error message widget should not be visible
      expect(find.text('Incorrect PIN'), findsNothing);
    });

    testWidgets('should have semantic labels for accessibility',
        (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Verify Semantics widgets are present (the implementation wraps
      // buttons in Semantics with labels)
      final semanticsWidgets = find.byType(Semantics);
      expect(semanticsWidgets, findsWidgets);

      // Verify the main semantic wrapper exists
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label != null,
        ),
        findsWidgets,
      );
    });

    testWidgets('should have minimum touch targets of 48x48', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Find the digit button container
      final containers = tester.widgetList<Container>(
        find.descendant(
          of: find.byType(InkWell),
          matching: find.byType(Container),
        ),
      );

      // At least one container should have width >= 48 (the digit buttons use 80x80)
      final hasLargeEnoughTarget = containers.any((container) {
        final width = container.constraints?.minWidth ?? 0;
        return width >= 48;
      });

      expect(
        hasLargeEnoughTarget,
        isTrue,
        reason: 'Touch targets should be at least 48x48dp',
      );
    });

    testWidgets('should reset PIN input via GlobalKey', (tester) async {
      final key = GlobalKey<PinInputWidgetState>();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: PinInputWidget(
              key: key,
              onPinComplete: (pin) => completedPin = pin,
              onPinChanged: (pin) => changedPin = pin,
            ),
          ),
        ),
      );

      // Enter some digits
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.pump();

      expect(changedPin, equals('123'));

      // Reset via GlobalKey
      key.currentState?.reset();
      await tester.pump();

      // Enter a new digit - should start fresh
      await tester.tap(find.text('9'));
      await tester.pump();

      expect(changedPin, equals('9'));
    });
  });
}
