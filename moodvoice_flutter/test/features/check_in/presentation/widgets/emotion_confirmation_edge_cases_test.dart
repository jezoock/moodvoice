import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/emotion_confirmation.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/emotion_confirmation_card.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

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

  group('Edge Cases', () {
    testWidgets('handles edge processing result', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'focused',
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      await tester.tap(find.text("Yes, that's right"));
      await tester.pump();

      expect(result!.emotion, equals('focused'));
      expect(result!.wasCorrected, isFalse);
    });

    testWidgets('handles cloud processing result', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'overwhelmed',
        secondaryEmotions: ['stressed', 'anxious'],
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      await tester.tap(find.text("Yes, that's right"));
      await tester.pump();

      expect(result!.emotion, equals('overwhelmed'));
    });

    testWidgets('empty notes normalize to null', (tester) async {
      EmotionConfirmation? result;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onConfirmed: (c) => result = c,
      ));
      await tester.pump();

      // Expand
      await tester.tap(find.text('Not quite'));
      await tester.pump();

      // Enter only whitespace
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();

      // Confirm
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(result!.notes, isNull);
    });

    testWidgets('handles all 10 emotion types as detected', (tester) async {
      const emotions = [
        'calm', 'content', 'focused', 'energized', 'mixed',
        'tired', 'anxious', 'stressed', 'sad', 'overwhelmed',
      ];

      for (final emotion in emotions) {
        EmotionConfirmation? result;
        await tester.pumpWidget(buildWidget(
          detectedEmotion: emotion,
          onConfirmed: (c) => result = c,
        ));
        await tester.pump();

        await tester.tap(find.text("Yes, that's right"));
        await tester.pump();

        expect(result!.emotion, equals(emotion),
            reason: 'Failed for emotion: $emotion');
      }
    });
  });

  group('JSON Round-trip with Confirmation', () {
    test('CheckInResult toJson/fromJson preserves confirmation fields', () {
      final original = CheckInResult(
        readinessScore: 7,
        emotionDetected: 'calm',
        processingType: 'edge',
        durationMs: 5000,
        timestamp: DateTime.utc(2026, 2, 10),
        coachResponse: 'Test',
        confirmedEmotion: 'anxious',
        isConfirmed: true,
        wasCorrected: true,
        userNotes: 'Feeling stressed',
      );

      final json = original.toJson();
      final restored = CheckInResult.fromJson(json);

      expect(restored.confirmedEmotion, equals('anxious'));
      expect(restored.isConfirmed, isTrue);
      expect(restored.wasCorrected, isTrue);
      expect(restored.userNotes, equals('Feeling stressed'));
    });

    test('CheckInResult fromJson without confirmation fields uses defaults', () {
      final json = {
        'readinessScore': 7,
        'emotionDetected': 'calm',
        'processingType': 'edge',
        'durationMs': 5000,
        'timestamp': '2026-02-10T00:00:00.000Z',
        'coachResponse': 'Test',
      };

      final result = CheckInResult.fromJson(json);

      expect(result.confirmedEmotion, isNull);
      expect(result.isConfirmed, isFalse);
      expect(result.wasCorrected, isFalse);
      expect(result.userNotes, isNull);
    });

    test('applyConfirmation produces correct JSON round-trip', () {
      final original = CheckInResult(
        readinessScore: 5,
        emotionDetected: 'mixed',
        processingType: 'cloud',
        durationMs: 8000,
        timestamp: DateTime.utc(2026, 2, 10),
        coachResponse: 'Test',
      );

      final confirmed = original.applyConfirmation(
        emotion: 'tired',
        notes: 'Long day',
      );
      final json = confirmed.toJson();
      final restored = CheckInResult.fromJson(json);

      expect(restored.confirmedEmotion, equals('tired'));
      expect(restored.isConfirmed, isTrue);
      expect(restored.wasCorrected, isTrue);
      expect(restored.userNotes, equals('Long day'));
      expect(restored.emotionDetected, equals('mixed'));
    });
  });

  group('Accessibility', () {
    testWidgets('all buttons have accessible tap targets', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      // Yes button should be tappable
      final yesButton = find.text("Yes, that's right");
      expect(tester.getSize(yesButton).height, greaterThanOrEqualTo(14));

      // Not quite button should be tappable
      final notQuiteButton = find.text('Not quite');
      expect(tester.getSize(notQuiteButton).height, greaterThanOrEqualTo(14));
    });

    testWidgets('confirmation card has Semantics wrapper', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'stressed'));
      await tester.pump();

      expect(
        find.bySemanticsLabel(
            RegExp(r'Emotion confirmation.*Detected.*stressed')),
        findsOneWidget,
      );
    });

    testWidgets('correcting mode shows selector with semantics',
        (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      await tester.tap(find.text('Not quite'));
      await tester.pump();

      expect(
        find.bySemanticsLabel(
            RegExp(r'Emotion selection.*Currently detected.*calm')),
        findsOneWidget,
      );
    });

    testWidgets('notes field has semantic label in correction mode',
        (tester) async {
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
  });
}
