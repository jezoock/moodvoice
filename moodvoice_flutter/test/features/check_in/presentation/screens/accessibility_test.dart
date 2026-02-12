import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';

class _MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool permissionGranted = true;
  bool recording = false;
  String? recordingPath;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<String> startRecording() async {
    recording = true;
    recordingPath = '/tmp/a11y_test.m4a';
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

void main() {
  late _MockVoiceCaptureDelegate mockDelegate;
  late VoiceCheckInService service;
  late VoiceProcessingService processingService;

  setUp(() {
    mockDelegate = _MockVoiceCaptureDelegate();
    service = VoiceCheckInService(delegate: mockDelegate);
    processingService = VoiceProcessingService(
      simulateDelay: false,
      random: Random(42),
    );
  });

  Widget buildTestWidget() {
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
        home: VoiceCheckInScreen(onBack: () {}),
      ),
    );
  }

  group('Accessibility', () {
    testWidgets('start recording button has semantic label', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final semantics = tester.getSemantics(
        find.byKey(const Key('start_recording_button')),
      );
      expect(semantics.label, contains('Start recording'));
    });

    testWidgets('back button has tooltip for screen readers', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);

      final iconButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.arrow_back),
          matching: find.byType(IconButton),
        ),
      );
      expect(iconButton.tooltip, equals('Back'));
    });

    testWidgets('processing phase has semantic live region', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Start recording
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      // Stop recording to trigger processing
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();

      // Verify processing text is present and accessible (edge default)
      expect(find.text('Analyzing on-device...'), findsOneWidget);

      // Find the Semantics widget wrapping processing content
      final semanticsFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label != null &&
            w.properties.label!.contains('Analyzing your voice on-device'),
      );
      expect(semanticsFinder, findsOneWidget);
    });

    testWidgets('permission denied has semantic live region', (tester) async {
      mockDelegate.permissionGranted = false;
      await tester.pumpWidget(buildTestWidget());

      // Trigger permission check
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();

      expect(find.text('Microphone access is needed'), findsOneWidget);

      // Verify Semantics wrapper exists with accessible label
      final semanticsFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label != null &&
            w.properties.label!.contains('Microphone permission required'),
      );
      expect(semanticsFinder, findsOneWidget);
    });

    testWidgets('network error has accessible Semantics label',
        (tester) async {
      final failingProcessor = _FailingVoiceProcessor(
        TimeoutException('timeout'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voiceCheckInServiceProvider.overrideWithValue(service),
            voiceProcessorProvider.overrideWithValue(failingProcessor),
            checkInRepositoryProvider
                .overrideWithValue(_MockCheckInRepository()),
          ],
          child: MaterialApp(
            home: VoiceCheckInScreen(onBack: () {}),
          ),
        ),
      );

      // Start and stop recording to trigger error
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();

      // Verify Semantics with liveRegion for screen readers
      final semanticsFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label != null &&
            w.properties.label!.contains('Connection lost') &&
            w.properties.liveRegion == true,
      );
      expect(semanticsFinder, findsOneWidget);
    });

    testWidgets('retry and fallback buttons have accessible labels',
        (tester) async {
      final failingProcessor = _FailingVoiceProcessor(
        TimeoutException('timeout'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voiceCheckInServiceProvider.overrideWithValue(service),
            voiceProcessorProvider.overrideWithValue(failingProcessor),
            checkInRepositoryProvider
                .overrideWithValue(_MockCheckInRepository()),
          ],
          child: MaterialApp(
            home: VoiceCheckInScreen(onBack: () {}),
          ),
        ),
      );

      // Trigger error state
      await tester.tap(find.byKey(const Key('start_recording_button')));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();

      // Verify buttons have descriptive text
      expect(find.text('Try edge processing'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      // Both buttons should be findable and tappable
      expect(find.byKey(const Key('try_edge_button')), findsOneWidget);
      expect(find.byKey(const Key('try_again_button')), findsOneWidget);
    });

    testWidgets('cloud processing has correct semantic label',
        (tester) async {
      // Use UncontrolledProviderScope to pre-resolve FutureProvider
      final container = ProviderContainer(
        overrides: [
          voiceCheckInServiceProvider.overrideWithValue(service),
          voiceProcessorProvider.overrideWithValue(
            _NeverCompleteVoiceProcessor(),
          ),
          checkInRepositoryProvider
              .overrideWithValue(_MockCheckInRepository()),
          processingPreferenceProvider.overrideWith(
            (ref) => Future.value(ProcessingPreference.cloud),
          ),
          connectivityProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      // Pre-resolve FutureProvider before building widget
      container.read(processingPreferenceProvider);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: VoiceCheckInScreen(onBack: () {}),
          ),
        ),
      );
      await tester.pump();

      // Start and stop recording
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('start_recording_button')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      await tester.runAsync(() async {
        await tester.tap(find.byIcon(Icons.stop));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();

      // Verify cloud processing Semantics
      final semanticsFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label != null &&
            w.properties.label!.contains('Processing your voice on server'),
      );
      expect(semanticsFinder, findsOneWidget);
    });
  });
}

/// VoiceProcessor that throws a given error (for error state testing)
class _FailingVoiceProcessor implements VoiceProcessor {
  _FailingVoiceProcessor(this._error);
  final Object _error;

  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) async {
    throw _error;
  }
}

/// VoiceProcessor that never completes (for processing phase testing)
class _NeverCompleteVoiceProcessor implements VoiceProcessor {
  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) {
    return Completer<CheckInResult>().future;
  }
}
