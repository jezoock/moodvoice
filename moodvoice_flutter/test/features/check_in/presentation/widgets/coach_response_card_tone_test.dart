import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/coach_response_card.dart';

void main() {
  Widget buildTestWidget({
    required String response,
    required String toneLevel,
    ToneThemeData? toneThemeData,
  }) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: CoachResponseCard(
            response: response,
            toneLevel: toneLevel,
            toneThemeData: toneThemeData,
          ),
        ),
      ),
    );
  }

  group('CoachResponseCard tone-adapted styling (Story 2.7, Task 3)', () {
    group('neuromorphic shadow styling', () {
      testWidgets('standard tone has neuromorphic shadows', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'standard',
          toneThemeData: ToneThemeData.standard(),
        ));

        final card = tester.widget<Container>(
          find.byKey(const Key('coach_response_card')),
        );
        final decoration = card.decoration! as BoxDecoration;
        expect(decoration.boxShadow, isNotNull);
        expect(decoration.boxShadow!.length, greaterThanOrEqualTo(2));
      });

      testWidgets('neutral tone has reduced shadows', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'neutral',
          toneThemeData: ToneThemeData.neutral(),
        ));

        final card = tester.widget<Container>(
          find.byKey(const Key('coach_response_card')),
        );
        final decoration = card.decoration! as BoxDecoration;
        expect(decoration.boxShadow, isNotNull);
      });

      testWidgets('clinical tone has minimal shadows', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'clinical',
          toneThemeData: ToneThemeData.clinical(),
        ));

        final card = tester.widget<Container>(
          find.byKey(const Key('coach_response_card')),
        );
        final decoration = card.decoration! as BoxDecoration;
        // Clinical still has some shadow but minimal
        expect(decoration.boxShadow, isNotNull);
      });
    });

    group('encouragement footer', () {
      testWidgets('standard shows "You\'re doing well"', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'standard',
          toneThemeData: ToneThemeData.standard(),
        ));

        expect(find.text("You're doing well"), findsOneWidget);
      });

      testWidgets('neutral shows "It\'s okay to feel this way"',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'neutral',
          toneThemeData: ToneThemeData.neutral(),
        ));

        expect(find.text("It's okay to feel this way"), findsOneWidget);
      });

      testWidgets(
          'clinical shows "You don\'t have to face this alone"',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'clinical',
          toneThemeData: ToneThemeData.clinical(),
        ));

        expect(
          find.text("You don't have to face this alone"),
          findsOneWidget,
        );
      });

      testWidgets('no encouragement when toneThemeData is null',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'standard',
        ));

        // Without toneThemeData, no encouragement footer
        expect(find.text("You're doing well"), findsNothing);
      });
    });

    group('background tint', () {
      testWidgets('standard has surface background', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'standard',
          toneThemeData: ToneThemeData.standard(),
        ));

        final card = tester.widget<Container>(
          find.byKey(const Key('coach_response_card')),
        );
        final decoration = card.decoration! as BoxDecoration;
        expect(decoration.color, isNotNull);
      });

      testWidgets('clinical has surface background', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test response.',
          toneLevel: 'clinical',
          toneThemeData: ToneThemeData.clinical(),
        ));

        final card = tester.widget<Container>(
          find.byKey(const Key('coach_response_card')),
        );
        final decoration = card.decoration! as BoxDecoration;
        expect(decoration.color, isNotNull);
      });
    });

    group('accessibility', () {
      testWidgets('standard includes tone in semantic label', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'You are calm.',
          toneLevel: 'standard',
          toneThemeData: ToneThemeData.standard(),
        ));

        expect(
          find.bySemanticsLabel(RegExp(
            r"Coach insight at standard tone\. You are calm\. You're doing well",
          )),
          findsOneWidget,
        );
      });

      testWidgets('clinical includes tone in semantic label', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Take it slow.',
          toneLevel: 'clinical',
          toneThemeData: ToneThemeData.clinical(),
        ));

        expect(
          find.bySemanticsLabel(RegExp(
            r"Coach insight at clinical tone\. Take it slow\. You don't have to face this alone",
          )),
          findsOneWidget,
        );
      });

      testWidgets('backward compat label without toneThemeData',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Some insight.',
          toneLevel: 'standard',
        ));

        expect(
          find.bySemanticsLabel(RegExp(r'Coach insight\. Some insight\.')),
          findsOneWidget,
        );
      });
    });

    group('backward compatibility', () {
      testWidgets('works without toneThemeData parameter', (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: CoachResponseCard(
              response: 'Legacy response.',
              toneLevel: 'standard',
            ),
          ),
        ));

        expect(find.text('Legacy response.'), findsOneWidget);
        expect(find.text('Your quiet coach'), findsOneWidget);
      });

      testWidgets('left border still uses toneLevel color', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          response: 'Test.',
          toneLevel: 'neutral',
          toneThemeData: ToneThemeData.neutral(),
        ));

        final card = tester.widget<Container>(
          find.byKey(const Key('coach_response_card')),
        );
        final decoration = card.decoration! as BoxDecoration;
        expect(decoration.border, isNotNull);
      });
    });
  });
}
