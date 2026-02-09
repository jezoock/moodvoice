import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/presentation/widgets/disclaimer_acknowledgment_checkbox.dart';

void main() {
  group('DisclaimerAcknowledgmentCheckbox', () {
    late bool isChecked;
    late bool onChangedCalled;

    setUp(() {
      isChecked = false;
      onChangedCalled = false;
    });

    Widget buildTestWidget({bool checked = false}) {
      return MaterialApp(
        home: Scaffold(
          body: DisclaimerAcknowledgmentCheckbox(
            isChecked: checked,
            onChanged: (value) {
              onChangedCalled = true;
              isChecked = value;
            },
          ),
        ),
      );
    }

    group('rendering', () {
      testWidgets('displays checkbox', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(Checkbox), findsOneWidget);
      });

      testWidgets('displays acknowledgment label text', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.textContaining('I have read and understand'),
          findsOneWidget,
        );
      });

      testWidgets('checkbox is unchecked when isChecked is false',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.value, isFalse);
      });

      testWidgets('checkbox is checked when isChecked is true', (tester) async {
        await tester.pumpWidget(buildTestWidget(checked: true));
        await tester.pumpAndSettle();

        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.value, isTrue);
      });
    });

    group('interactions', () {
      testWidgets('tapping checkbox calls onChanged with true', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        expect(onChangedCalled, isTrue);
        expect(isChecked, isTrue);
      });

      testWidgets('tapping label calls onChanged', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('I have read'));
        await tester.pumpAndSettle();

        expect(onChangedCalled, isTrue);
        expect(isChecked, isTrue);
      });

      testWidgets('tapping checked checkbox calls onChanged with false',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(checked: true));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        expect(onChangedCalled, isTrue);
        expect(isChecked, isFalse);
      });
    });

    group('accessibility', () {
      testWidgets('has semantic label', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // The checkbox should have accessibility semantics
        final semantics = find.bySemanticsLabel(
          RegExp('I have read and understand'),
        );
        expect(semantics, findsWidgets);
      });

      testWidgets('touch target is at least 48dp', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final checkbox = find.byType(Checkbox);
        final size = tester.getSize(checkbox);

        // Checkbox with padding should be at least 48dp
        expect(size.height, greaterThanOrEqualTo(48.0));
        expect(size.width, greaterThanOrEqualTo(48.0));
      });
    });
  });
}
