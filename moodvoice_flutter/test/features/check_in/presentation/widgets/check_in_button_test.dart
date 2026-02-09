import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/check_in_button.dart';

void main() {
  Widget buildTestWidget({VoidCallback? onPressed}) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: CheckInButton(
            onPressed: onPressed ?? () {},
          ),
        ),
      ),
    );
  }

  group('CheckInButton', () {
    testWidgets('renders mic icon', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.byIcon(Icons.mic), findsOneWidget);
    });

    testWidgets('renders "Check In" label', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text('Check In'), findsOneWidget);
    });

    testWidgets('calls onPressed when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(buildTestWidget(onPressed: () => tapped = true));

      await tester.tap(find.byType(CheckInButton));
      expect(tapped, isTrue);
    });

    testWidgets('has semantic label for accessibility', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final semantics = tester.getSemantics(find.byType(CheckInButton));
      expect(semantics.label, contains('Start voice check-in'));
    });

    testWidgets('button has minimum 48dp touch target', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // The button itself should be 80dp (larger than minimum)
      final buttonFinder = find.byType(CheckInButton);
      final size = tester.getSize(buttonFinder);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('uses primary color accent', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Find the mic icon and verify it or its container uses primary color
      final icon = tester.widget<Icon>(find.byIcon(Icons.mic));
      expect(icon.color, equals(AppColors.textPrimary));
    });
  });
}
