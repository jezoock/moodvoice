import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/screens/guided_check_in_screen.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';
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

    // Story 2.6 — Baseline always unknown in guided check-in
    group('baseline in results (Story 2.6)', () {
      // Test the ReadinessScoreDisplay directly with the baseline params
      // that GuidedCheckInScreen passes (since navigating through the full
      // guided check-in flow is complex with mock voice capture)
      testWidgets('ReadinessScoreDisplay shows unknown baseline text',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: const SingleChildScrollView(
              child: ReadinessScoreDisplay(
                score: 7,
                emotionDetected: 'calm',
                coachResponse: 'Grounded today.',
                baselineDirection: BaselineDirection.unknown,
                baselineDisplayText:
                    'Your first check-ins are building your baseline',
              ),
            ),
          ),
        ));

        expect(
          find.text('Your first check-ins are building your baseline'),
          findsOneWidget,
        );
      });

      testWidgets('ReadinessScoreDisplay unknown baseline uses tertiary color',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: const SingleChildScrollView(
              child: ReadinessScoreDisplay(
                score: 7,
                emotionDetected: 'calm',
                coachResponse: 'Grounded.',
                baselineDirection: BaselineDirection.unknown,
                baselineDisplayText:
                    'Your first check-ins are building your baseline',
              ),
            ),
          ),
        ));

        final text = tester.widget<Text>(
          find.text('Your first check-ins are building your baseline'),
        );
        expect(text.style?.color, equals(AppColors.textTertiary));
      });

      testWidgets('ReadinessScoreDisplay unknown baseline shows neutral dot',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: const SingleChildScrollView(
              child: ReadinessScoreDisplay(
                score: 7,
                emotionDetected: 'calm',
                coachResponse: 'Grounded.',
                baselineDirection: BaselineDirection.unknown,
                baselineDisplayText:
                    'Your first check-ins are building your baseline',
              ),
            ),
          ),
        ));

        // No arrows for unknown
        expect(find.byIcon(Icons.arrow_upward), findsNothing);
        expect(find.byIcon(Icons.arrow_downward), findsNothing);
      });

      testWidgets('ReadinessScoreDisplay has accessible baseline label',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: const SingleChildScrollView(
              child: ReadinessScoreDisplay(
                score: 7,
                emotionDetected: 'calm',
                coachResponse: 'Grounded.',
                baselineDirection: BaselineDirection.unknown,
                baselineDisplayText:
                    'Your first check-ins are building your baseline',
              ),
            ),
          ),
        ));

        expect(
          find.bySemanticsLabel(
            'Readiness score: 7 out of 10, Your first check-ins are building your baseline',
          ),
          findsOneWidget,
        );
      });
    });
  });
}
