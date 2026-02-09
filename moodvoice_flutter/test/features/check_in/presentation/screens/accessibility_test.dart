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

      // Verify processing text is present and accessible
      expect(find.text('Analyzing your voice...'), findsOneWidget);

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
  });
}
