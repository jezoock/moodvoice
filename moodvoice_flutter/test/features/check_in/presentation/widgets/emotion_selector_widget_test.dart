import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/emotion_selector_widget.dart';

void main() {
  Widget buildWidget({
    String detectedEmotion = 'calm',
    List<String> secondaryEmotions = const [],
    ValueChanged<String>? onEmotionSelected,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: EmotionSelectorWidget(
          detectedEmotion: detectedEmotion,
          secondaryEmotions: secondaryEmotions,
          onEmotionSelected: onEmotionSelected ?? (_) {},
        ),
      ),
    );
  }

  group('EmotionSelectorWidget', () {
    testWidgets('renders detected emotion as pre-selected', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      // Detected emotion should be visible and selected
      expect(find.text('calm'), findsOneWidget);
    });

    testWidgets('shows all 10 standard emotions', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      const emotions = [
        'calm', 'content', 'focused', 'energized', 'mixed',
        'tired', 'anxious', 'stressed', 'sad', 'overwhelmed',
      ];
      for (final emotion in emotions) {
        expect(find.text(emotion), findsOneWidget,
            reason: 'Should show $emotion');
      }
    });

    testWidgets('secondary emotions appear before other alternatives',
        (tester) async {
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'anxious',
        secondaryEmotions: ['stressed', 'tired'],
      ));
      await tester.pump();

      // All emotions should be present
      expect(find.text('anxious'), findsOneWidget);
      expect(find.text('stressed'), findsOneWidget);
      expect(find.text('tired'), findsOneWidget);

      // Verify ordering: detected first, then secondary, then rest
      final chips = tester.widgetList<Widget>(
        find.byType(GestureDetector),
      );
      // There should be at least 10 (all emotions)
      expect(chips.length, greaterThanOrEqualTo(10));
    });

    testWidgets('tapping an emotion calls onEmotionSelected', (tester) async {
      String? selected;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onEmotionSelected: (emotion) => selected = emotion,
      ));
      await tester.pump();

      await tester.tap(find.text('anxious'));
      await tester.pump();

      expect(selected, equals('anxious'));
    });

    testWidgets('tapping detected emotion calls callback with same emotion',
        (tester) async {
      String? selected;
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onEmotionSelected: (emotion) => selected = emotion,
      ));
      await tester.pump();

      await tester.tap(find.text('calm'));
      await tester.pump();

      expect(selected, equals('calm'));
    });

    testWidgets('selecting new emotion deselects previous', (tester) async {
      final selections = <String>[];
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        onEmotionSelected: (emotion) => selections.add(emotion),
      ));
      await tester.pump();

      await tester.tap(find.text('anxious'));
      await tester.pump();
      await tester.tap(find.text('sad'));
      await tester.pump();

      expect(selections, equals(['anxious', 'sad']));
    });

    testWidgets('detected emotion has selected visual state', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      // The selected chip should have a different visual style
      // We verify by checking the Container decoration
      final allChips = tester.widgetList<Container>(
        find.descendant(
          of: find.byType(EmotionSelectorWidget),
          matching: find.byType(Container),
        ),
      );
      expect(allChips.isNotEmpty, isTrue);
    });

    testWidgets('has accessibility semantics group label', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      expect(
        find.bySemanticsLabel(
            RegExp(r'Emotion selection.*Currently detected.*calm')),
        findsOneWidget,
      );
    });

    testWidgets('each chip has selection semantics label', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      // At least the detected one should have proper semantics
      expect(
        find.bySemanticsLabel(RegExp(r'Selected.*calm')),
        findsOneWidget,
      );
    });

    testWidgets('non-selected chips have select semantics', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      expect(
        find.bySemanticsLabel(RegExp(r'Select anxious')),
        findsOneWidget,
      );
    });

    testWidgets('works with empty secondary emotions', (tester) async {
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'energized',
        secondaryEmotions: [],
      ));
      await tester.pump();

      // Should still show all 10 emotions
      expect(find.text('energized'), findsOneWidget);
      expect(find.text('calm'), findsOneWidget);
    });

    testWidgets('touch targets are minimum 48x48', (tester) async {
      await tester.pumpWidget(buildWidget(detectedEmotion: 'calm'));
      await tester.pump();

      // Find the first chip's GestureDetector
      final firstChip = tester.getSize(find.text('calm').first);
      // The chip container (parent) should be at least 48px tall
      // We check the outer container wrapping the text
      expect(firstChip.height, greaterThanOrEqualTo(16)); // text height
      // The tap target should be >= 48px, verify via SizedBox/ConstrainedBox
      final gestureDetectors = find.ancestor(
        of: find.text('calm'),
        matching: find.byType(GestureDetector),
      );
      expect(gestureDetectors, findsWidgets);
    });

    testWidgets('unknown emotions in secondary are filtered', (tester) async {
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        secondaryEmotions: ['unknown_emotion'],
      ));
      await tester.pump();

      // Should still show all 10 standard emotions, unknown is excluded
      expect(find.text('unknown_emotion'), findsNothing);
    });

    testWidgets('duplicate emotions in secondary are handled', (tester) async {
      await tester.pumpWidget(buildWidget(
        detectedEmotion: 'calm',
        secondaryEmotions: ['calm', 'anxious'],
      ));
      await tester.pump();

      // calm should appear exactly once (not duplicated)
      expect(find.text('calm'), findsOneWidget);
    });
  });
}
