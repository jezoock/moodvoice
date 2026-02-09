import 'dart:math';

import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';

/// Abstraction over VoiceCaptureService for testability
/// Implementations: real VoiceCaptureService wrapper, mock for tests
abstract class VoiceCaptureDelegate {
  Future<bool> hasPermission();
  Future<String> startRecording();
  Future<String?> stopRecording();
  Future<double> getAmplitude();
  Future<bool> isRecording();
  Future<void> deleteRecording(String path);
}

/// Service managing voice check-in sessions (Story 2.1)
/// Wraps VoiceCaptureDelegate with session lifecycle + silence detection
class VoiceCheckInService {
  VoiceCheckInService({required this.delegate});

  final VoiceCaptureDelegate delegate;
  CheckInSession? _currentSession;

  /// Check microphone permission
  Future<bool> hasPermission() => delegate.hasPermission();

  /// Start a new check-in session
  Future<CheckInSession> startCheckIn() async {
    final id = _generateId();
    final audioPath = await delegate.startRecording();

    _currentSession = CheckInSession(
      id: id,
      audioPath: audioPath,
      startedAt: DateTime.now().toUtc(),
      status: CheckInSessionStatus.recording,
    );

    return _currentSession!;
  }

  /// Stop the current recording
  Future<CheckInSession?> stopCheckIn() async {
    if (_currentSession == null) return null;

    await delegate.stopRecording();
    _currentSession = _currentSession!.copyWith(
      status: CheckInSessionStatus.stopped,
      stoppedAt: DateTime.now().toUtc(),
    );

    final result = _currentSession;
    return result;
  }

  /// Cancel the current check-in and delete audio
  Future<CheckInSession?> cancelCheckIn() async {
    if (_currentSession == null) return null;

    final audioPath = _currentSession!.audioPath;
    if (await delegate.isRecording()) {
      await delegate.stopRecording();
    }
    if (audioPath != null) {
      await delegate.deleteRecording(audioPath);
    }

    _currentSession = _currentSession!.copyWith(
      status: CheckInSessionStatus.cancelled,
    );

    final result = _currentSession;
    _currentSession = null;
    return result;
  }

  /// Get current amplitude, clamped to 0.0-1.0
  Future<double> getAmplitude() async {
    final raw = await delegate.getAmplitude();
    return raw.clamp(0.0, 1.0);
  }

  String _generateId() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomSuffix = random.nextInt(999999).toString().padLeft(6, '0');
    return '$timestamp-$randomSuffix';
  }
}

/// Detects silence by counting consecutive low-amplitude samples
/// Each sample represents ~100ms of audio (polling interval)
class SilenceDetector {
  SilenceDetector({
    this.threshold = 0.05,
    this.requiredDuration = const Duration(seconds: 3),
  }) : _requiredSamples = (requiredDuration.inMilliseconds / 100).ceil();

  final double threshold;
  final Duration requiredDuration;
  final int _requiredSamples;
  int _consecutiveSilentSamples = 0;

  bool get isSilent => _consecutiveSilentSamples >= _requiredSamples;

  void addSample(double amplitude) {
    if (amplitude < threshold) {
      _consecutiveSilentSamples++;
    } else {
      _consecutiveSilentSamples = 0;
    }
  }

  void reset() {
    _consecutiveSilentSamples = 0;
  }
}
