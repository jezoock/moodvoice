import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/voice_check_in_state.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';

class MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool permissionGranted = true;
  bool recording = false;
  String? recordingPath;
  double currentAmplitude = 0.0;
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

  @override
  Future<int> saveResult(CheckInResult result) async {
    saved.add(result);
    return saved.length;
  }

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async => saved;

  @override
  Future<List<CheckInResult>> getAllResults() async => saved;

  @override
  Future<void> deleteAll() async => saved.clear();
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
        checkInRepositoryProvider
            .overrideWithValue(_MockCheckInRepository()),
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

      // Should show processing indicator
      expect(find.text('Analyzing your voice...'), findsOneWidget);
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
  });
}
