import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/emotion_confirmation.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/emotion_confirmation_card.dart';

void main() {
  Widget buildWidget({
    String detectedEmotion = 'calm',
    List<String> secondaryEmotions = const [],
    ValueChanged<EmotionConfirmation>? onConfirmed,
    VoidCallback? onSkipped,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: EmotionConfirmationCard(
            detectedEmotion: detectedEmotion,
            secondaryEmotions: secondaryEmotions,
            onConfirmed: onConfirmed ?? (_) {},
            onSkipped: onSkipped ?? () {},
          ),
        ),
      ),
    );
  }

  group('EmotionConfirmationCard', () {
    testWidgets('renders initial collapsed state with prompt', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(find.text('Does this feel right?'), findsOneWidget);
      expect(find.text("Yes, that's right"), findsOneWidget);
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('tapping Yes confirms detected emotion', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      await tester.tap(find.text("Yes, that's right"));
      await tester.pump();

      expect(result, isNotNull);
      expect(result!.emotion, equals('calm'));
      expect(result!.wasCorrected, isFalse);
      expect(result!.notes, isNull);
    });

    testWidgets('tapping Not quite expands to show emotion selector',
        (tester) async {
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        secondaryEmotions: ['anxious'],
      ));
      await tester.pump();

      await tester.tap(find.text('Not quite'));
      await tester.pump();

      // Should show emotion selector with alternatives
      expect(find.text('anxious'), findsOneWidget);
      // Should show notes field
      expect(find.text('Add a note (optional)'), findsOneWidget);
      // Should show confirm button
      expect(find.text('Confirm'), findsOneWidget);
    });

    testWidgets('tapping Skip calls onSkipped', (tester) async {
      var skipped = false;
      await tester.pumpWidget(buildWidget(
        onSkipped: () => skipped = true,
      ));
      await tester.pump();

      await tester.tap(find.text('Skip'));
      await tester.pump();

      expect(skipped, isTrue);
    });

    testWidgets('correcting emotion sends wasCorrected true', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        secondaryEmotions: ['anxious'],
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      // Expand to correction mode
      await tester.tap(find.text('Not quite'));
      await tester.pump();

      // Select a different emotion
      await tester.tap(find.text('anxious'));
      await tester.pump();

      // Confirm
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(result, isNotNull);
      expect(result!.emotion, equals('anxious'));
      expect(result!.wasCorrected, isTrue);
    });

    testWidgets('notes field captures text', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      // Expand to correction mode
      await tester.tap(find.text('Not quite'));
      await tester.pump();

      // Enter notes
      await tester.enterText(
        find.byType(TextField),
        'Work stress',
      );
      await tester.pump();

      // Confirm (keep calm selected)
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(result, isNotNull);
      expect(result!.notes, equals('Work stress'));
    });

    testWidgets('notes field has max 200 character limit', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      await tester.tap(find.text('Not quite'));
      await tester.pump();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.maxLength, equals(200));
    });

    testWidgets('empty notes are sent as null', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      // Expand, don't enter notes, confirm
      await tester.tap(find.text('Not quite'));
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(result, isNotNull);
      expect(result!.notes, isNull);
    });

    testWidgets('confirming same emotion in correction mode sets wasCorrected false',
        (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      // Expand, keep calm selected, confirm
      await tester.tap(find.text('Not quite'));
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(result, isNotNull);
      expect(result!.emotion, equals('calm'));
      expect(result!.wasCorrected, isFalse);
    });

    testWidgets('has accessibility group semantics', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      expect(
        find.bySemanticsLabel(RegExp(r'Emotion confirmation.*Detected.*calm')),
        findsOneWidget,
      );
    });

    testWidgets('Yes button has accessible label', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(find.text("Yes, that's right"), findsOneWidget);
    });

    testWidgets('Not quite button has accessible label', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(find.text('Not quite'), findsOneWidget);
    });

    testWidgets('Skip button has accessible label', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('notes field has accessible label', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      await tester.tap(find.text('Not quite'));
      await tester.pump();

      expect(
        find.bySemanticsLabel(
            RegExp(r'Optional note about how you.re feeling')),
        findsOneWidget,
      );
    });

    testWidgets('secondary emotions passed to selector', (tester) async {
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        secondaryEmotions: ['stressed', 'tired'],
      ));
      await tester.pump();

      await tester.tap(find.text('Not quite'));
      await tester.pump();

      // Secondary emotions should be visible in selector
      expect(find.text('stressed'), findsOneWidget);
      expect(find.text('tired'), findsOneWidget);
    });

    testWidgets('correction flow preserves selected emotion after notes input',
        (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        secondaryEmotions: ['anxious'],
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      await tester.tap(find.text('Not quite'));
      await tester.pump();

      // Select different emotion
      await tester.tap(find.text('anxious'));
      await tester.pump();

      // Enter notes
      await tester.enterText(find.byType(TextField), 'Feeling on edge');
      await tester.pump();

      // Confirm
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(result!.emotion, equals('anxious'));
      expect(result!.wasCorrected, isTrue);
      expect(result!.notes, equals('Feeling on edge'));
    });
  });
}
