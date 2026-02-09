import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/coach_response_card.dart';

void main() {
  Widget buildTestWidget({
    required String response,
    required String toneLevel,
  }) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: CoachResponseCard(
          response: response,
          toneLevel: toneLevel,
        ),
      ),
    );
  }

  group('CoachResponseCard', () {
    testWidgets('displays response text', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          response: "I'm hearing a steady energy in your voice today.",
          toneLevel: 'standard',
        ),
      );

      expect(
        find.text("I'm hearing a steady energy in your voice today."),
        findsOneWidget,
      );
    });

    testWidgets('shows "Your quiet coach" header', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          response: 'Some response.',
          toneLevel: 'standard',
        ),
      );

      expect(find.text('Your quiet coach'), findsOneWidget);
    });

    testWidgets('uses standard tone styling', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          response: 'Warm response.',
          toneLevel: 'standard',
        ),
      );

      // Should use standard tone primary color for accent
      final card = tester.widget<Container>(
        find.byKey(const Key('coach_response_card')),
      );
      final decoration = card.decoration! as BoxDecoration;
      expect(decoration.border, isNotNull);
    });

    testWidgets('uses neutral tone styling', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          response: 'Measured response.',
          toneLevel: 'neutral',
        ),
      );

      final card = tester.widget<Container>(
        find.byKey(const Key('coach_response_card')),
      );
      final decoration = card.decoration! as BoxDecoration;
      expect(decoration.border, isNotNull);
    });

    testWidgets('uses clinical tone styling', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          response: 'Gentle response.',
          toneLevel: 'clinical',
        ),
      );

      final card = tester.widget<Container>(
        find.byKey(const Key('coach_response_card')),
      );
      final decoration = card.decoration! as BoxDecoration;
      expect(decoration.border, isNotNull);
    });

    testWidgets('has semantic label for accessibility', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          response: 'Your voice is calm.',
          toneLevel: 'standard',
        ),
      );

      expect(
        find.bySemanticsLabel(RegExp('Coach insight.*Your voice is calm.')),
        findsOneWidget,
      );
    });
  });
}
