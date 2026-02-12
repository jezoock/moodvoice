import 'dart:async';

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
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

// ignore_for_file: deprecated_member_use

class _MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool recording = false;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<String> startRecording() async {
    recording = true;
    return '/tmp/indicator_test.m4a';
  }

  @override
  Future<String?> stopRecording() async {
    recording = false;
    return '/tmp/indicator_test.m4a';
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

/// A processor that never completes — avoids pending timer issues.
/// We only care about the indicator text shown while processing.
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

void main() {
  late _MockVoiceCaptureDelegate mockDelegate;
  late VoiceCheckInService service;

  setUp(() {
    mockDelegate = _MockVoiceCaptureDelegate();
    service = VoiceCheckInService(delegate: mockDelegate);
  });

  Widget buildTestWidget({
    required ProviderContainer container,
  }) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: VoiceCheckInScreen(onBack: () {}),
      ),
    );
  }

  ProviderContainer createContainer({
    ProcessingPreference? preference,
    bool online = true,
  }) {
    return ProviderContainer(
      overrides: [
        voiceCheckInServiceProvider.overrideWithValue(service),
        voiceProcessorProvider
            .overrideWithValue(_NeverCompleteVoiceProcessor()),
        checkInRepositoryProvider.overrideWithValue(_MockCheckInRepository()),
        if (preference != null)
          processingPreferenceProvider.overrideWith(
            (ref) => Future.value(preference),
          ),
        connectivityProvider.overrideWithValue(online),
      ],
    );
  }

  /// Helper: pre-resolve FutureProvider on container, then build widget.
  /// This ensures processingPreferenceProvider is AsyncData before any
  /// widget interaction reads it.
  Future<void> pumpWithResolvedProvider(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    container.read(processingPreferenceProvider);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpWidget(buildTestWidget(container: container));
    await tester.pump();
  }

  /// Helper: record and stop, leaving widget in processing phase.
  Future<void> recordAndStop(WidgetTester tester) async {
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
  }

  group('Processing Indicator', () {
    testWidgets('shows "Analyzing on-device..." for edge processing',
        (tester) async {
      final container = createContainer(
        preference: ProcessingPreference.edge,
      );
      addTearDown(container.dispose);

      await pumpWithResolvedProvider(tester, container);
      await recordAndStop(tester);

      expect(find.text('Analyzing on-device...'), findsOneWidget);
    });

    testWidgets('shows "Processing on server..." for cloud processing',
        (tester) async {
      final container = createContainer(
        preference: ProcessingPreference.cloud,
      );
      addTearDown(container.dispose);

      await pumpWithResolvedProvider(tester, container);
      await recordAndStop(tester);

      expect(find.text('Processing on server...'), findsOneWidget);
    });

    testWidgets(
        'shows "Analyzing on-device..." when cloud preferred but offline',
        (tester) async {
      final container = createContainer(
        preference: ProcessingPreference.cloud,
        online: false,
      );
      addTearDown(container.dispose);

      await pumpWithResolvedProvider(tester, container);
      await recordAndStop(tester);

      expect(find.text('Analyzing on-device...'), findsOneWidget);
    });
  });
}
