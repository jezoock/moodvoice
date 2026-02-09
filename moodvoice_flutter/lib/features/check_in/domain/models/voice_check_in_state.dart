import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';

/// State for the voice check-in flow (Story 2.1)
/// Tracks recording state, amplitude, silence detection, and errors
class VoiceCheckInState {
  const VoiceCheckInState({
    this.session,
    this.isRecording = false,
    this.recordingDuration = Duration.zero,
    this.amplitude = 0.0,
    this.silenceDetected = false,
    this.error,
  });

  final CheckInSession? session;
  final bool isRecording;
  final Duration recordingDuration;
  final double amplitude;
  final bool silenceDetected;
  final String? error;

  VoiceCheckInState copyWith({
    CheckInSession? session,
    bool? isRecording,
    Duration? recordingDuration,
    double? amplitude,
    bool? silenceDetected,
    String? error,
    bool clearError = false,
    bool clearSession = false,
  }) {
    return VoiceCheckInState(
      session: clearSession ? null : (session ?? this.session),
      isRecording: isRecording ?? this.isRecording,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      amplitude: amplitude ?? this.amplitude,
      silenceDetected: silenceDetected ?? this.silenceDetected,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
