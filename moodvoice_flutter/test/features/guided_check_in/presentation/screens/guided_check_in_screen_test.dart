import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/screens/guided_check_in_screen.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_capture_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mock VoiceCaptureService that doesn't require platform channels
class MockVoiceCaptureService {
  bool _hasPermission = true;
  bool _isRecording = false;

  Future<bool> hasPermission() async => _hasPermission;
  Future<void> startRecording(String path) async => _isRecording = true;
  Future<String?> stopRecording() async {
    _isRecording = false;
    return '/tmp/test.m4a';
  }

  Future<double> getAmplitude() async => 0.5;
  bool get isRecording => _isRecording;
  void dispose() {}

  void setPermission(bool granted) => _hasPermission = granted;
}

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget buildTestWidget({
    VoidCallback? onBack,
    VoidCallback? onComplete,
    bool permissionGranted = true,
    List<Override> extraOverrides = const [],
  }) {
    final mockVoiceCaptureService = MockVoiceCaptureService();
    mockVoiceCaptureService.setPermission(permissionGranted);

    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        voiceProcessingServiceProvider.overrideWithValue(
          VoiceProcessingService(
            random: Random(42),
            simulateDelay: false,
          ),
        ),
        ...extraOverrides,
      ],
      child: MaterialApp(
        home: GuidedCheckInScreen(
          onBack: onBack ?? () {},
          onComplete: onComplete ?? () {},
        ),
      ),
    );
  }

  group('GuidedCheckInScreen', () {
    group('tutorial phase', () {
      testWidgets('shows tutorial overlay initially', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Tutorial overlay should be visible
        expect(find.text('Speak naturally about how you feel'), findsOneWidget);
        expect(find.text('Step 1 of 3'), findsOneWidget);
      });

      testWidgets('advances through tutorial steps', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Step 1 → Got it
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        expect(find.text("We're listening..."), findsOneWidget);

        // Step 2 → Next
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Your results'), findsOneWidget);
      });

      testWidgets('transitions to recording phase after tutorial',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        // Go through all tutorial steps
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();

        // Should now show recording UI with mic
        expect(find.text('Ready when you are'), findsOneWidget);
        expect(find.byIcon(Icons.mic), findsOneWidget);
      });
    });

    group('recording phase', () {
      Future<void> skipTutorial(WidgetTester tester) async {
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();
      }

      testWidgets('shows mic button for recording', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();
        await skipTutorial(tester);

        expect(find.byKey(const Key('mic_button')), findsOneWidget);
      });
    });

    group('back navigation', () {
      testWidgets('calls onBack when back is tapped', (tester) async {
        var wentBack = false;
        await tester.pumpWidget(
          buildTestWidget(
            onBack: () => wentBack = true,
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.arrow_back));
        expect(wentBack, isTrue);
      });
    });

    group('screen layout', () {
      testWidgets('has dark background', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
        expect(scaffold.backgroundColor, isNotNull);
      });

      testWidgets('wraps content in SafeArea', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump();

        expect(find.byType(SafeArea), findsWidgets);
      });
    });
  });
}
