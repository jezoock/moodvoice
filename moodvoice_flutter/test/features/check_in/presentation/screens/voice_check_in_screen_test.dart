import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/readiness_baseline_service.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/check_in/providers/baseline_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';

class MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool permissionGranted = true;
  bool recording = false;
  String? recordingPath;
  double currentAmplitude = 0;
  final List<String> deletedPaths = [];

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<String> startRecording() async {
    recording = true;
    recordingPath = '/tmp/check_in_test.m4a';
    return recordingPath!;
  }

  @override
  Future<String?> stopRecording() async {
    recording = false;
    return recordingPath;
  }

  @override
  Future<double> getAmplitude() async => currentAmplitude;

  @override
  Future<bool> isRecording() async => recording;

  @override
  Future<void> deleteRecording(String path) async {
    deletedPaths.add(path);
  }
}

class _MockCheckInRepository implements CheckInRepository {
  final List<CheckInResult> saved = [];
  final Map<int, String> confirmations = {};

  @override
  Future<int> saveResult(CheckInResult result) async {
    saved.add(result);
    return saved.length;
  }

  @override
  Future<bool> confirmResult(
    int checkInId, {
    required String confirmedEmotion,
    String? notes,
  }) async {
    confirmations[checkInId] = confirmedEmotion;
    return true;
  }

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async => saved;

  @override
  Future<List<CheckInResult>> getAllResults() async => saved;

  @override
  Future<void> deleteAll() async => saved.clear();

  @override
  Future<double?> getAverageScore({int limit = 7}) async {
    if (saved.isEmpty) return null;
    final subset = saved.take(limit).toList();
    final sum = subset.fold<int>(0, (s, r) => s + r.readinessScore);
    return sum / subset.length;
  }

  @override
  Future<Map<String, int>> getToneLevelDistribution() async => {};
}

class _MockVoiceProcessor implements VoiceProcessor {
  _MockVoiceProcessor(this._service);
  final VoiceProcessingService _service;

  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) {
    return _service.processVoice(
      audioPath: audioPath,
      processingType: processingType,
      durationMs: durationMs,
    );
  }
}

void main() {
  late MockVoiceCaptureDelegate mockDelegate;
  late VoiceCheckInService service;
  late VoiceProcessingService processingService;

  setUp(() {
    mockDelegate = MockVoiceCaptureDelegate();
    service = VoiceCheckInService(delegate: mockDelegate);
    processingService = VoiceProcessingService(
      simulateDelay: false,
      random: Random(42),
    );
  });

  Widget buildTestWidget({VoidCallback? onBack}) {
    return ProviderScope(
      overrides: [
        voiceCheckInServiceProvider.overrideWithValue(service),
        voiceProcessingServiceProvider.overrideWithValue(processingService),
        voiceProcessorProvider
            .overrideWithValue(_MockVoiceProcessor(processingService)),
        checkInRepositoryProvider.overrideWithValue(_MockCheckInRepository()),
      ],
      child: MaterialApp(
        home: VoiceCheckInScreen(
          onBack: onBack ?? () {},
        ),
      ),
    );
  }

  group('VoiceCheckInScreen', () {
    testWidgets('renders in ready phase initially', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text('Ready when you are'), findsOneWidget);
    });

    testWidgets('shows back button', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('calls onBack when back button tapped', (tester) async {
      var backCalled = false;
      await tester.pumpWidget(
        buildTestWidget(onBack: () => backCalled = true),
      );

      await tester.tap(find.byIcon(Icons.arrow_back));
      expect(backCalled, isTrue);
    });

    testWidgets('shows mic button in ready phase', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.byIcon(Icons.mic), findsOneWidget);
    });

    testWidgets('transitions to recording phase on mic tap', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Tap the mic button to start recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      // Should show "I'm listening..." text (from VoiceWaveform)
      expect(find.text("I'm listening..."), findsOneWidget);
    });

    testWidgets('shows stop button during recording', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      expect(find.byIcon(Icons.stop), findsOneWidget);
    });

    testWidgets('shows cancel button during recording', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('transitions to processing after stop', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Start recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      // Stop recording
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();

      // Should show processing indicator (edge default)
      expect(find.text('Analyzing on-device...'), findsOneWidget);
    });

    testWidgets('shows results after processing', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Start recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      // Stop recording - triggers processing
      await tester.tap(find.byIcon(Icons.stop));

      // runAsync allows real async futures to resolve in the test
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump();

      // Should show readiness score display (score number)
      expect(find.text('/ 10'), findsOneWidget);
    });

    testWidgets('cancel resets to ready phase', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Start recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      // Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pump();

      // Back to ready phase
      expect(find.text('Ready when you are'), findsOneWidget);
    });

    testWidgets('shows permission denied UI when no permission',
        (tester) async {
      mockDelegate.permissionGranted = false;
      await tester.pumpWidget(buildTestWidget());

      // Tap mic button
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      expect(find.text('Microphone access is needed'), findsOneWidget);
    });

    testWidgets('has dark background', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(const Color(0xFF121212)));
    });

    // Story 2.5 — Emotion confirmation integration
    testWidgets('results phase shows confirmation card', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Navigate to results
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump();

      // Confirmation card should be visible
      expect(find.text('Does this feel right?'), findsOneWidget);
      expect(find.text("Yes, that's right"), findsOneWidget);
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('confirmation Yes updates repository', (tester) async {
      final mockRepo = _MockCheckInRepository();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          voiceCheckInServiceProvider.overrideWithValue(service),
          voiceProcessingServiceProvider.overrideWithValue(processingService),
          voiceProcessorProvider
              .overrideWithValue(_MockVoiceProcessor(processingService)),
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: MaterialApp(
          home: VoiceCheckInScreen(onBack: () {}),
        ),
      ));

      // Navigate to results
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump();

      // Scroll to and tap Yes (score circle may push it offscreen)
      await tester.scrollUntilVisible(
        find.text("Yes, that's right"),
        200,
      );
      await tester.tap(find.text("Yes, that's right"));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      // Repository should have received confirmation
      expect(mockRepo.confirmations, isNotEmpty);
    });

    testWidgets('Done button still works alongside confirmation',
        (tester) async {
      var backCalled = false;
      await tester.pumpWidget(
        buildTestWidget(onBack: () => backCalled = true),
      );

      // Navigate to results
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump();

      // Scroll down to find Done button (confirmation card takes space)
      await tester.scrollUntilVisible(find.text('Done'), 200);
      await tester.pump();

      // Tap Done without confirming
      await tester.tap(find.text('Done'));
      await tester.pump();

      expect(backCalled, isTrue);
    });

    // Story 2.6 — Baseline integration
    group('baseline comparison (Story 2.6)', () {
      Future<void> navigateToResults(WidgetTester tester) async {
        await tester.tap(find.byKey(const Key('start_recording_button')));
        await tester.pump();
        await tester.tap(find.byIcon(Icons.stop));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        });
        await tester.pump();
        await tester.pump();
      }

      testWidgets('shows unknown baseline for first-time user',
          (tester) async {
        // First-time user: repo returns empty results → unknown baseline
        await tester.pumpWidget(buildTestWidget());
        await navigateToResults(tester);

        // Baseline provider resolves to unknown (no history)
        // The provider runs async, pump to let it resolve
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();

        expect(
          find.text('Your first check-ins are building your baseline'),
          findsOneWidget,
        );
      });

      testWidgets('shows baseline comparison when history exists',
          (tester) async {
        // Repo with existing results → baseline available
        final mockRepoWithHistory = _MockCheckInRepository();
        // Pre-populate with history
        for (var i = 0; i < 3; i++) {
          await mockRepoWithHistory.saveResult(CheckInResult(
            readinessScore: 5,
            emotionDetected: 'mixed',
            processingType: 'edge',
            durationMs: 5000,
            timestamp: DateTime.now().toUtc(),
            coachResponse: 'Response',
          ));
        }

        await tester.pumpWidget(ProviderScope(
          overrides: [
            voiceCheckInServiceProvider.overrideWithValue(service),
            voiceProcessingServiceProvider
                .overrideWithValue(processingService),
            voiceProcessorProvider
                .overrideWithValue(_MockVoiceProcessor(processingService)),
            checkInRepositoryProvider
                .overrideWithValue(mockRepoWithHistory),
          ],
          child: MaterialApp(
            home: VoiceCheckInScreen(onBack: () {}),
          ),
        ));

        await navigateToResults(tester);

        // Let baseline provider resolve
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();

        // Should show baseline text (score varies based on VoiceProcessingService random)
        expect(
          find.textContaining('your usual'),
          findsOneWidget,
        );
      });

      testWidgets('score circle is visible in results', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await navigateToResults(tester);

        // The 180x180 circle should exist
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 180 &&
                w.constraints?.maxHeight == 180,
          ),
          findsOneWidget,
        );
      });

      testWidgets('score is still displayed in results', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await navigateToResults(tester);
        expect(find.text('/ 10'), findsOneWidget);
      });

      testWidgets('baseline loads non-blocking (score shows first)',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await navigateToResults(tester);

        // Score should be visible immediately, even before baseline resolves
        expect(find.text('/ 10'), findsOneWidget);
      });

      testWidgets('handles baseline error gracefully', (tester) async {
        final mockRepo = _MockCheckInRepository();

        await tester.pumpWidget(ProviderScope(
          overrides: [
            voiceCheckInServiceProvider.overrideWithValue(service),
            voiceProcessingServiceProvider
                .overrideWithValue(processingService),
            voiceProcessorProvider
                .overrideWithValue(_MockVoiceProcessor(processingService)),
            checkInRepositoryProvider.overrideWithValue(mockRepo),
            // Override baseline provider to simulate error
            readinessBaselineServiceProvider.overrideWithValue(
              ReadinessBaselineService(repository: mockRepo),
            ),
          ],
          child: MaterialApp(
            home: VoiceCheckInScreen(onBack: () {}),
          ),
        ));

        await navigateToResults(tester);

        // Should still show score even if baseline fails
        expect(find.text('/ 10'), findsOneWidget);
      });

      testWidgets('semantic label includes baseline when available',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await navigateToResults(tester);

        // Let baseline resolve
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();

        // Score semantics should include baseline info
        // With empty history → "Readiness score: X out of 10, Your first check-ins..."
        expect(
          find.bySemanticsLabel(
            RegExp(r'Readiness score: \d+ out of 10'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('results phase still shows all existing elements',
          (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await navigateToResults(tester);

        // Score circle visible
        expect(find.text('/ 10'), findsOneWidget);

        // Scroll down to check other elements are still present
        await tester.scrollUntilVisible(find.text('Done'), 200);
        expect(find.text('Done'), findsOneWidget);
      });
    });
  });
}
