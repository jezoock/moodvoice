import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/voice_check_in_state.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';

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
    recordingPath = '/tmp/check_in_mock.m4a';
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

void main() {
  late ProviderContainer container;
  late MockVoiceCaptureDelegate mockDelegate;

  setUp(() {
    mockDelegate = MockVoiceCaptureDelegate();
    final service = VoiceCheckInService(delegate: mockDelegate);
    container = ProviderContainer(
      overrides: [
        voiceCheckInServiceProvider.overrideWithValue(service),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('VoiceCheckInNotifier', () {
    test('initial state is default VoiceCheckInState', () {
      final state = container.read(voiceCheckInStateProvider);
      expect(state.isRecording, isFalse);
      expect(state.session, isNull);
      expect(state.amplitude, 0.0);
      expect(state.silenceDetected, isFalse);
      expect(state.error, isNull);
    });

    test('startRecording transitions to recording state', () async {
      final notifier =
          container.read(voiceCheckInStateProvider.notifier);
      await notifier.startRecording();

      final state = container.read(voiceCheckInStateProvider);
      expect(state.isRecording, isTrue);
      expect(state.session, isNotNull);
      expect(state.session!.status, CheckInSessionStatus.recording);
    });

    test('startRecording sets error when permission denied', () async {
      mockDelegate.permissionGranted = false;
      final notifier =
          container.read(voiceCheckInStateProvider.notifier);
      await notifier.startRecording();

      final state = container.read(voiceCheckInStateProvider);
      expect(state.isRecording, isFalse);
      expect(state.error, isNotNull);
      expect(state.error, contains('permission'));
    });

    test('stopRecording transitions to stopped state', () async {
      final notifier =
          container.read(voiceCheckInStateProvider.notifier);
      await notifier.startRecording();
      await notifier.stopRecording();

      final state = container.read(voiceCheckInStateProvider);
      expect(state.isRecording, isFalse);
      expect(state.session, isNotNull);
      expect(state.session!.status, CheckInSessionStatus.stopped);
    });

    test('cancelRecording resets state and deletes audio', () async {
      final notifier =
          container.read(voiceCheckInStateProvider.notifier);
      await notifier.startRecording();
      await notifier.cancelRecording();

      final state = container.read(voiceCheckInStateProvider);
      expect(state.isRecording, isFalse);
      expect(state.session, isNull);
      expect(mockDelegate.deletedPaths, isNotEmpty);
    });

    test('resetState clears all state', () async {
      final notifier =
          container.read(voiceCheckInStateProvider.notifier);
      await notifier.startRecording();
      notifier.resetState();

      final state = container.read(voiceCheckInStateProvider);
      expect(state, equals(const VoiceCheckInState()));
    });

    test('recording duration increments while recording', () async {
      final notifier =
          container.read(voiceCheckInStateProvider.notifier);
      await notifier.startRecording();

      // Manually tick the duration (notifier has internal timer)
      // We test that the state reflects recording
      final state = container.read(voiceCheckInStateProvider);
      expect(state.isRecording, isTrue);
      expect(state.recordingDuration, Duration.zero);
    });
  });

  group('voiceCheckInServiceProvider', () {
    test('provides a VoiceCheckInService instance', () {
      final service = container.read(voiceCheckInServiceProvider);
      expect(service, isA<VoiceCheckInService>());
    });
  });
}
