import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

class _MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool recording = false;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<String> startRecording() async {
    recording = true;
    return '/tmp/cloud_error_test.m4a';
  }

  @override
  Future<String?> stopRecording() async {
    recording = false;
    return '/tmp/cloud_error_test.m4a';
  }

  @override
  Future<double> getAmplitude() async => 0;

  @override
  Future<bool> isRecording() async => recording;

  @override
  Future<void> deleteRecording(String path) async {}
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

class _FailingVoiceProcessor implements VoiceProcessor {
  Object? errorToThrow;

  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return CheckInResult.now(
      readinessScore: 7,
      emotionDetected: 'calm',
      processingType: 'cloud',
      durationMs: durationMs,
      coachResponse: 'Test response',
    );
  }
}

void main() {
  late _MockVoiceCaptureDelegate mockDelegate;
  late VoiceCheckInService service;
  late _FailingVoiceProcessor failingProcessor;

  setUp(() {
    mockDelegate = _MockVoiceCaptureDelegate();
    service = VoiceCheckInService(delegate: mockDelegate);
    failingProcessor = _FailingVoiceProcessor();
  });

  Widget buildTestWidget({
    required VoiceProcessor processor,
  }) {
    return ProviderScope(
      overrides: [
        voiceCheckInServiceProvider.overrideWithValue(service),
        voiceProcessorProvider.overrideWithValue(processor),
        checkInRepositoryProvider.overrideWithValue(_MockCheckInRepository()),
      ],
      child: MaterialApp(
        home: VoiceCheckInScreen(onBack: () {}),
      ),
    );
  }

  Future<void> triggerProcessing(WidgetTester tester) async {
    // Start recording
    await tester.tap(find.byKey(const Key('start_recording_button')));
    await tester.pump();

    // Stop recording to trigger processing
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
  }

  group('Cloud Error Handling', () {
    testWidgets('shows network error UI on TimeoutException', (tester) async {
      failingProcessor.errorToThrow = TimeoutException('Connection timed out');

      await tester.pumpWidget(buildTestWidget(processor: failingProcessor));
      await triggerProcessing(tester);

      // Should show network error UI
      expect(find.text('Connection lost'), findsOneWidget);
      expect(
        find.text('Switch to edge processing or try again?'),
        findsOneWidget,
      );
    });

    testWidgets('shows Try edge processing button', (tester) async {
      failingProcessor.errorToThrow = TimeoutException('timeout');

      await tester.pumpWidget(buildTestWidget(processor: failingProcessor));
      await triggerProcessing(tester);

      expect(find.text('Try edge processing'), findsOneWidget);
      expect(find.byKey(const Key('try_edge_button')), findsOneWidget);
    });

    testWidgets('shows Try again button', (tester) async {
      failingProcessor.errorToThrow = TimeoutException('timeout');

      await tester.pumpWidget(buildTestWidget(processor: failingProcessor));
      await triggerProcessing(tester);

      expect(find.text('Try again'), findsOneWidget);
      expect(find.byKey(const Key('try_again_button')), findsOneWidget);
    });

    testWidgets('Try again button returns to processing phase', (tester) async {
      // First call fails, second succeeds
      final callCount = 0;
      failingProcessor.errorToThrow = TimeoutException('timeout');

      await tester.pumpWidget(buildTestWidget(processor: failingProcessor));
      await triggerProcessing(tester);

      // Verify network error is shown
      expect(find.text('Connection lost'), findsOneWidget);

      // Now make the processor succeed on retry
      failingProcessor.errorToThrow = null;

      // Tap Try again
      await tester.tap(find.byKey(const Key('try_again_button')));
      await tester.pump();

      // Should show processing or results (not network error anymore)
      // The retry may succeed immediately since we cleared the error
      expect(find.text('Connection lost'), findsNothing);
    });

    testWidgets('network error UI has cloud_off icon', (tester) async {
      failingProcessor.errorToThrow = TimeoutException('timeout');

      await tester.pumpWidget(buildTestWidget(processor: failingProcessor));
      await triggerProcessing(tester);

      expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    });
  });
}
