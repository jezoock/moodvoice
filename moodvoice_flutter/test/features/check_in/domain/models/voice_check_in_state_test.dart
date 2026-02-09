import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/voice_check_in_state.dart';

void main() {
  group('VoiceCheckInState', () {
    test('creates with default values', () {
      const state = VoiceCheckInState();

      expect(state.session, isNull);
      expect(state.isRecording, isFalse);
      expect(state.recordingDuration, Duration.zero);
      expect(state.amplitude, 0.0);
      expect(state.silenceDetected, isFalse);
      expect(state.error, isNull);
    });

    test('creates with all fields', () {
      final session = CheckInSession(
        id: 'test-id',
        startedAt: DateTime.utc(2026, 2, 9),
      );

      final state = VoiceCheckInState(
        session: session,
        isRecording: true,
        recordingDuration: const Duration(seconds: 30),
        amplitude: 0.75,
        silenceDetected: false,
        error: null,
      );

      expect(state.session, session);
      expect(state.isRecording, isTrue);
      expect(state.recordingDuration, const Duration(seconds: 30));
      expect(state.amplitude, 0.75);
    });

    test('copyWith updates specified fields', () {
      const state = VoiceCheckInState();
      final updated = state.copyWith(
        isRecording: true,
        amplitude: 0.5,
      );

      expect(updated.isRecording, isTrue);
      expect(updated.amplitude, 0.5);
      expect(updated.session, isNull);
      expect(updated.silenceDetected, isFalse);
    });

    test('copyWith preserves unchanged fields', () {
      final state = VoiceCheckInState(
        isRecording: true,
        amplitude: 0.8,
        recordingDuration: const Duration(seconds: 10),
      );

      final updated = state.copyWith(silenceDetected: true);

      expect(updated.isRecording, isTrue);
      expect(updated.amplitude, 0.8);
      expect(updated.recordingDuration, const Duration(seconds: 10));
      expect(updated.silenceDetected, isTrue);
    });

    test('copyWith with clearError resets error to null', () {
      final state = VoiceCheckInState(error: 'Something went wrong');
      final updated = state.copyWith(clearError: true);

      expect(updated.error, isNull);
    });

    test('copyWith with clearSession resets session to null', () {
      final session = CheckInSession(
        id: 'test-id',
        startedAt: DateTime.utc(2026, 2, 9),
      );
      final state = VoiceCheckInState(session: session);
      final updated = state.copyWith(clearSession: true);

      expect(updated.session, isNull);
    });

    test('copyWith clearError false does not clear error', () {
      final state = VoiceCheckInState(error: 'Error message');
      final updated = state.copyWith(clearError: false, amplitude: 0.5);

      expect(updated.error, 'Error message');
      expect(updated.amplitude, 0.5);
    });

    test('copyWith can set error', () {
      const state = VoiceCheckInState();
      final updated = state.copyWith(error: 'Permission denied');

      expect(updated.error, 'Permission denied');
    });

    test('copyWith can set session', () {
      const state = VoiceCheckInState();
      final session = CheckInSession(
        id: 'new-session',
        startedAt: DateTime.utc(2026, 2, 9),
      );
      final updated = state.copyWith(session: session);

      expect(updated.session, session);
      expect(updated.session!.id, 'new-session');
    });
  });
}
