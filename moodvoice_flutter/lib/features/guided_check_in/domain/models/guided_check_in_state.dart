import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Phases of the guided first check-in flow (Story 1.8, Task 7)
enum GuidedCheckInPhase {
  tutorial,
  permission,
  recording,
  processing,
  results,
  completion,
}

/// State for the guided check-in screen
class GuidedCheckInState {
  const GuidedCheckInState({
    this.currentPhase = GuidedCheckInPhase.tutorial,
    this.isRecording = false,
    this.recordingDuration = Duration.zero,
    this.checkInResult,
    this.error,
    this.permissionDenied = false,
  });

  final GuidedCheckInPhase currentPhase;
  final bool isRecording;
  final Duration recordingDuration;
  final CheckInResult? checkInResult;
  final String? error;
  final bool permissionDenied;

  GuidedCheckInState copyWith({
    GuidedCheckInPhase? currentPhase,
    bool? isRecording,
    Duration? recordingDuration,
    CheckInResult? checkInResult,
    String? error,
    bool? permissionDenied,
    bool clearError = false,
    bool clearResult = false,
  }) {
    return GuidedCheckInState(
      currentPhase: currentPhase ?? this.currentPhase,
      isRecording: isRecording ?? this.isRecording,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      checkInResult: clearResult ? null : (checkInResult ?? this.checkInResult),
      error: clearError ? null : (error ?? this.error),
      permissionDenied: permissionDenied ?? this.permissionDenied,
    );
  }
}
