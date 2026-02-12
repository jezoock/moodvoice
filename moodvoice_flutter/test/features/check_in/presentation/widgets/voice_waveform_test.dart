import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/voice_waveform.dart';

void main() {
  Widget buildTestWidget({
    double amplitude = 0.0,
    Duration recordingDuration = Duration.zero,
    bool silenceDetected = false,
    bool disableAnimations = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(
              disableAnimations: disableAnimations,
            ),
            child: VoiceWaveform(
              amplitude: amplitude,
              recordingDuration: recordingDuration,
              silenceDetected: silenceDetected,
            ),
          ),
        ),
      ),
    );
  }

  group('VoiceWaveform', () {
    testWidgets('displays "I\'m listening..." text', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text("I'm listening..."), findsOneWidget);
    });

    testWidgets('displays recording duration in MM:SS format', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          recordingDuration: const Duration(minutes: 1, seconds: 23),
        ),
      );
      expect(find.text('1:23'), findsOneWidget);
    });

    testWidgets('displays 0:00 for zero duration', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text('0:00'), findsOneWidget);
    });

    testWidgets('shows silence detected message', (tester) async {
      await tester.pumpWidget(buildTestWidget(silenceDetected: true));
      expect(find.text('Silence detected — tap to finish'), findsOneWidget);
    });

    testWidgets('does not show silence message when not detected',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text('Silence detected — tap to finish'), findsNothing);
    });

    testWidgets('renders amplitude indicator', (tester) async {
      await tester.pumpWidget(buildTestWidget(amplitude: 0.5));
      // Should contain the pulsing circle custom paint or container
      expect(find.byType(VoiceWaveform), findsOneWidget);
    });

    testWidgets('handles high amplitude', (tester) async {
      await tester.pumpWidget(buildTestWidget(amplitude: 1));
      expect(find.byType(VoiceWaveform), findsOneWidget);
    });

    testWidgets('handles zero amplitude', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.byType(VoiceWaveform), findsOneWidget);
    });

    testWidgets('formats duration with padded seconds', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          recordingDuration: const Duration(seconds: 5),
        ),
      );
      expect(find.text('0:05'), findsOneWidget);
    });

    testWidgets('formats double-digit minutes', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          recordingDuration: const Duration(minutes: 12, seconds: 34),
        ),
      );
      expect(find.text('12:34'), findsOneWidget);
    });
  });
}
