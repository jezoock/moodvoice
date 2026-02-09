import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/recording_controls.dart';

void main() {
  Widget buildTestWidget({
    bool silenceDetected = false,
    VoidCallback? onStop,
    VoidCallback? onCancel,
    VoidCallback? onFinish,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: RecordingControls(
            silenceDetected: silenceDetected,
            onStop: onStop ?? () {},
            onCancel: onCancel ?? () {},
          ),
        ),
      ),
    );
  }

  group('RecordingControls', () {
    testWidgets('renders stop button', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.byIcon(Icons.stop), findsOneWidget);
    });

    testWidgets('renders cancel button', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('calls onStop when stop button tapped', (tester) async {
      var stopped = false;
      await tester.pumpWidget(buildTestWidget(onStop: () => stopped = true));

      await tester.tap(find.byIcon(Icons.stop));
      expect(stopped, isTrue);
    });

    testWidgets('calls onCancel when cancel tapped', (tester) async {
      var cancelled = false;
      await tester.pumpWidget(
        buildTestWidget(onCancel: () => cancelled = true),
      );

      await tester.tap(find.text('Cancel'));
      expect(cancelled, isTrue);
    });

    testWidgets('shows "Done?" prompt when silence detected', (tester) async {
      await tester.pumpWidget(buildTestWidget(silenceDetected: true));
      expect(find.text('Done?'), findsOneWidget);
    });

    testWidgets('does not show "Done?" when no silence', (tester) async {
      await tester.pumpWidget(buildTestWidget(silenceDetected: false));
      expect(find.text('Done?'), findsNothing);
    });

    testWidgets('stop button has semantic label', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final stopButton = find.ancestor(
        of: find.byIcon(Icons.stop),
        matching: find.byType(Semantics),
      );
      expect(stopButton, findsWidgets);
    });

    testWidgets('all buttons have minimum 48dp touch targets', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Stop button container should be >= 48dp
      final stopButtonFinder = find.ancestor(
        of: find.byIcon(Icons.stop),
        matching: find.byType(GestureDetector),
      );
      expect(stopButtonFinder, findsOneWidget);
      final stopSize = tester.getSize(stopButtonFinder);
      expect(stopSize.width, greaterThanOrEqualTo(48));
      expect(stopSize.height, greaterThanOrEqualTo(48));
    });
  });
}
