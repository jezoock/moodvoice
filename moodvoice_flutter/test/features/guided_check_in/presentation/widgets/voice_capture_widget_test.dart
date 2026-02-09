import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/voice_capture_widget.dart';

void main() {
  Widget buildTestWidget({
    bool isRecording = false,
    bool permissionDenied = false,
    Duration recordingDuration = Duration.zero,
    double amplitude = 0.0,
    VoidCallback? onStartRecording,
    VoidCallback? onStopRecording,
    VoidCallback? onOpenSettings,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: VoiceCaptureWidget(
          isRecording: isRecording,
          permissionDenied: permissionDenied,
          recordingDuration: recordingDuration,
          amplitude: amplitude,
          onStartRecording: onStartRecording ?? () {},
          onStopRecording: onStopRecording ?? () {},
          onOpenSettings: onOpenSettings ?? () {},
        ),
      ),
    );
  }

  group('VoiceCaptureWidget', () {
    group('idle state', () {
      testWidgets('shows mic icon when not recording', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.byIcon(Icons.mic), findsOneWidget);
      });

      testWidgets('shows "Ready when you are" text', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.text('Ready when you are'), findsOneWidget);
      });

      testWidgets('shows "Tap to begin" instruction', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.text('Tap to begin'), findsOneWidget);
      });

      testWidgets('calls onStartRecording when mic button is tapped',
          (tester) async {
        var started = false;
        await tester.pumpWidget(
          buildTestWidget(
            onStartRecording: () => started = true,
          ),
        );

        await tester.tap(find.byKey(const Key('mic_button')));
        expect(started, isTrue);
      });
    });

    group('recording state', () {
      testWidgets('shows stop icon when recording', (tester) async {
        await tester.pumpWidget(buildTestWidget(isRecording: true));

        expect(find.byIcon(Icons.stop), findsOneWidget);
      });

      testWidgets('shows "I\'m listening..." text when recording',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(isRecording: true));

        expect(find.text("I'm listening..."), findsOneWidget);
      });

      testWidgets('shows "Tap to finish" instruction when recording',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(isRecording: true));

        expect(find.text('Tap to finish'), findsOneWidget);
      });

      testWidgets('displays recording duration', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            isRecording: true,
            recordingDuration: const Duration(seconds: 15),
          ),
        );

        expect(find.text('0:15'), findsOneWidget);
      });

      testWidgets('displays recording duration with minutes', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            isRecording: true,
            recordingDuration: const Duration(minutes: 1, seconds: 5),
          ),
        );

        expect(find.text('1:05'), findsOneWidget);
      });

      testWidgets('calls onStopRecording when tapped during recording',
          (tester) async {
        var stopped = false;
        await tester.pumpWidget(
          buildTestWidget(
            isRecording: true,
            onStopRecording: () => stopped = true,
          ),
        );

        await tester.tap(find.byKey(const Key('mic_button')));
        expect(stopped, isTrue);
      });
    });

    group('permission denied state', () {
      testWidgets('shows permission denied message', (tester) async {
        await tester.pumpWidget(buildTestWidget(permissionDenied: true));

        expect(
          find.textContaining('Microphone access is needed'),
          findsOneWidget,
        );
      });

      testWidgets('shows Open Settings button when permission denied',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(permissionDenied: true));

        expect(find.text('Open Settings'), findsOneWidget);
      });

      testWidgets('calls onOpenSettings when Open Settings is tapped',
          (tester) async {
        var settingsOpened = false;
        await tester.pumpWidget(
          buildTestWidget(
            permissionDenied: true,
            onOpenSettings: () => settingsOpened = true,
          ),
        );

        await tester.tap(find.text('Open Settings'));
        expect(settingsOpened, isTrue);
      });
    });

    group('accessibility', () {
      testWidgets('mic button has semantic label when idle', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(
          find.bySemanticsLabel('Start recording'),
          findsOneWidget,
        );
      });

      testWidgets('mic button has semantic label when recording',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(isRecording: true));

        expect(
          find.bySemanticsLabel('Stop recording'),
          findsOneWidget,
        );
      });

      testWidgets('mic button meets 48dp minimum touch target', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final buttonSize = tester.getSize(find.byKey(const Key('mic_button')));
        expect(buttonSize.width, greaterThanOrEqualTo(72));
        expect(buttonSize.height, greaterThanOrEqualTo(72));
      });
    });
  });
}
