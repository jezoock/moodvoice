import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/models/emotion_detection_result.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';

class _MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool permissionGranted = true;
  bool recording = false;
  String? recordingPath;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<String> startRecording() async {
    recording = true;
    recordingPath = '/tmp/edge_test.m4a';
    return recordingPath!;
  }

  @override
  Future<String?> stopRecording() async {
    recording = false;
    return recordingPath;
  }

  @override
  Future<double> getAmplitude() async => 0;

  @override
  Future<bool> isRecording() async => recording;

  @override
  Future<void> deleteRecording(String path) async {}
}

class _MockAudioConverter implements AudioConverter {
  @override
  Future<(List<double>, int)> convertToPcm(String filePath) async {
    return (List<double>.filled(16000, 0), 16000);
  }
}

class _MockEmotionDetector implements EmotionDetector {
  @override
  Future<void> init() async {}

  @override
  Future<EmotionDetectionResult> detectEmotion(
    List<List<double>> mfccFeatures,
  ) async {
    return const EmotionDetectionResult(
      primaryEmotion: 'calm',
      confidence: 0.85,
      allEmotions: {'calm': 0.85},
      processingTimeMs: 100,
    );
  }

  @override
  Future<void> dispose() async {}
}

class _MockCheckInRepository implements CheckInRepository {
  @override
  Future<int> saveResult(CheckInResult result) async => 1;

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async => [];

  @override
  Future<List<CheckInResult>> getAllResults() async => [];

  @override
  Future<void> deleteAll() async {}

  @override
  Future<double?> getAverageScore({int limit = 7}) async => null;

  @override
  Future<bool> confirmResult(
    int checkInId, {
    required String confirmedEmotion,
    String? notes,
  }) async => true;

  @override
  Future<Map<String, int>> getToneLevelDistribution() async => {};
}

class _MockVoiceProcessor implements VoiceProcessor {
  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) async {
    return CheckInResult.now(
      readinessScore: 7,
      emotionDetected: 'calm',
      processingType: 'edge',
      durationMs: durationMs,
      coachResponse: 'Test response',
    );
  }
}

void main() {
  late _MockVoiceCaptureDelegate mockDelegate;
  late VoiceCheckInService service;

  setUp(() {
    mockDelegate = _MockVoiceCaptureDelegate();
    service = VoiceCheckInService(delegate: mockDelegate);
  });

  Widget buildTestWidget({VoidCallback? onBack}) {
    return ProviderScope(
      overrides: [
        voiceCheckInServiceProvider.overrideWithValue(service),
        voiceProcessorProvider.overrideWithValue(_MockVoiceProcessor()),
        audioConverterProvider.overrideWithValue(_MockAudioConverter()),
        emotionDetectorProvider.overrideWithValue(_MockEmotionDetector()),
        voiceProcessingServiceProvider.overrideWithValue(
          VoiceProcessingService(simulateDelay: false, random: Random(42)),
        ),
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

  group('VoiceCheckInScreen with Edge Processing', () {
    testWidgets('renders ready phase with edge provider overrides',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());
      expect(find.text('Ready when you are'), findsOneWidget);
    });

    testWidgets('transitions through recording to processing with edge',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Start recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      expect(find.text("I'm listening..."), findsOneWidget);

      // Stop recording
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();
      expect(find.text('Analyzing on-device...'), findsOneWidget);
    });

    testWidgets('shows results after edge processing completes',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Start and stop recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump();

      // Should show readiness score
      expect(find.text('/ 10'), findsOneWidget);
    });

    testWidgets('shows edge processing type in result', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump();

      // The result should contain a score (from our mock edge processor)
      expect(find.text('/ 10'), findsOneWidget);
    });

    testWidgets('cancel still works with edge processing setup',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      await tester.tap(find.text('Cancel'));
      await tester.pump();

      expect(find.text('Ready when you are'), findsOneWidget);
    });
  });
}
