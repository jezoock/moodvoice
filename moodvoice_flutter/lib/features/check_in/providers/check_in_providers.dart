import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/voice_check_in_state.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_capture_service.dart';

/// Adapter wrapping VoiceCaptureService as VoiceCaptureDelegate
class _VoiceCaptureDelegateAdapter implements VoiceCaptureDelegate {
  _VoiceCaptureDelegateAdapter(this._service);
  final VoiceCaptureService _service;

  @override
  Future<bool> hasPermission() => _service.hasPermission();

  @override
  Future<String> startRecording() => _service.startRecording();

  @override
  Future<String?> stopRecording() => _service.stopRecording();

  @override
  Future<double> getAmplitude() async {
    final amp = await _service.getAmplitude();
    return amp.current;
  }

  @override
  Future<bool> isRecording() => _service.isRecording();

  @override
  Future<void> deleteRecording(String path) => _service.deleteRecording(path);
}

/// Voice check-in service provider
/// Reuses VoiceCaptureService from guided_check_in via adapter
final voiceCheckInServiceProvider = Provider<VoiceCheckInService>((ref) {
  final captureService = VoiceCaptureService();
  ref.onDispose(captureService.dispose);
  return VoiceCheckInService(
    delegate: _VoiceCaptureDelegateAdapter(captureService),
  );
});

/// Voice check-in state notifier provider
final voiceCheckInStateProvider =
    StateNotifierProvider<VoiceCheckInNotifier, VoiceCheckInState>((ref) {
  final service = ref.watch(voiceCheckInServiceProvider);
  return VoiceCheckInNotifier(service);
});

/// StateNotifier managing voice check-in flow (Story 2.1)
class VoiceCheckInNotifier extends StateNotifier<VoiceCheckInState> {
  VoiceCheckInNotifier(this._service) : super(const VoiceCheckInState());

  final VoiceCheckInService _service;
  Timer? _durationTimer;
  Timer? _amplitudeTimer;
  final SilenceDetector _silenceDetector = SilenceDetector();

  /// Start a voice check-in recording
  Future<void> startRecording() async {
    final hasPermission = await _service.hasPermission();
    if (!hasPermission) {
      state = state.copyWith(error: 'Microphone permission denied');
      return;
    }

    try {
      final session = await _service.startCheckIn();
      state = state.copyWith(
        session: session,
        isRecording: true,
        recordingDuration: Duration.zero,
        amplitude: 0,
        silenceDetected: false,
        clearError: true,
      );

      _startTimers();
    } on Exception catch (e) {
      state = state.copyWith(error: 'Failed to start recording: $e');
    }
  }

  /// Stop recording
  Future<void> stopRecording() async {
    _cancelTimers();

    final stopped = await _service.stopCheckIn();
    if (stopped != null) {
      state = state.copyWith(
        session: stopped,
        isRecording: false,
      );
    }
  }

  /// Cancel recording and delete audio
  Future<void> cancelRecording() async {
    _cancelTimers();
    _silenceDetector.reset();

    await _service.cancelCheckIn();
    state = const VoiceCheckInState();
  }

  /// Reset all state for a new check-in
  void resetState() {
    _cancelTimers();
    _silenceDetector.reset();
    state = const VoiceCheckInState();
  }

  void _startTimers() {
    _durationTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (state.isRecording) {
          state = state.copyWith(
            recordingDuration:
                state.recordingDuration + const Duration(seconds: 1),
          );
        }
      },
    );

    _amplitudeTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) async {
        if (!state.isRecording) return;
        try {
          final amplitude = await _service.getAmplitude();
          _silenceDetector.addSample(amplitude);
          state = state.copyWith(
            amplitude: amplitude,
            silenceDetected: _silenceDetector.isSilent,
          );
        } on Exception catch (_) {
          // Ignore amplitude errors during recording
        }
      },
    );
  }

  void _cancelTimers() {
    _durationTimer?.cancel();
    _durationTimer = null;
    _amplitudeTimer?.cancel();
    _amplitudeTimer = null;
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }
}
