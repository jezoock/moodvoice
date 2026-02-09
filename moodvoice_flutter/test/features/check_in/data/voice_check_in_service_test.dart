import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';

/// Mock VoiceCaptureService for testing VoiceCheckInService
/// Cannot use the real VoiceCaptureService (requires platform channels)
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
  late VoiceCheckInService service;
  late MockVoiceCaptureDelegate mockDelegate;

  setUp(() {
    mockDelegate = MockVoiceCaptureDelegate();
    service = VoiceCheckInService(delegate: mockDelegate);
  });

  group('VoiceCheckInService', () {
    test('hasPermission delegates to capture service', () async {
      mockDelegate.permissionGranted = true;
      expect(await service.hasPermission(), isTrue);

      mockDelegate.permissionGranted = false;
      expect(await service.hasPermission(), isFalse);
    });

    test('startCheckIn creates a new session with recording status', () async {
      final session = await service.startCheckIn();

      expect(session.id, isNotEmpty);
      expect(session.status, CheckInSessionStatus.recording);
      expect(session.audioPath, '/tmp/check_in_mock.m4a');
      expect(session.startedAt, isNotNull);
    });

    test('startCheckIn generates unique IDs', () async {
      final session1 = await service.startCheckIn();
      // Reset mock for second call
      mockDelegate.recording = false;
      final session2 = await service.startCheckIn();

      expect(session1.id, isNot(equals(session2.id)));
    });

    test('stopCheckIn returns session with stopped status', () async {
      await service.startCheckIn();
      final stopped = await service.stopCheckIn();

      expect(stopped, isNotNull);
      expect(stopped!.status, CheckInSessionStatus.stopped);
      expect(stopped.audioPath, '/tmp/check_in_mock.m4a');
      expect(stopped.stoppedAt, isNotNull);
    });

    test('stopCheckIn returns null when no active session', () async {
      final stopped = await service.stopCheckIn();
      expect(stopped, isNull);
    });

    test('cancelCheckIn deletes audio and returns cancelled session', () async {
      await service.startCheckIn();
      final cancelled = await service.cancelCheckIn();

      expect(cancelled, isNotNull);
      expect(cancelled!.status, CheckInSessionStatus.cancelled);
      expect(mockDelegate.deletedPaths, contains('/tmp/check_in_mock.m4a'));
    });

    test('cancelCheckIn returns null when no active session', () async {
      final cancelled = await service.cancelCheckIn();
      expect(cancelled, isNull);
    });

    test('getAmplitude returns normalized value', () async {
      mockDelegate.currentAmplitude = 0.75;
      final amplitude = await service.getAmplitude();
      expect(amplitude, 0.75);
    });

    test('getAmplitude clamps to 0.0-1.0 range', () async {
      mockDelegate.currentAmplitude = -5.0;
      expect(await service.getAmplitude(), 0.0);

      mockDelegate.currentAmplitude = 1.5;
      expect(await service.getAmplitude(), 1.0);
    });
  });

  group('SilenceDetector', () {
    late SilenceDetector detector;

    setUp(() {
      detector = SilenceDetector(
        threshold: 0.05,
        requiredDuration: const Duration(seconds: 3),
      );
    });

    test('does not detect silence initially', () {
      expect(detector.isSilent, isFalse);
    });

    test('detects silence after threshold duration of low amplitude', () {
      // Simulate 3 seconds of silence at 100ms intervals
      for (var i = 0; i < 30; i++) {
        detector.addSample(0.01);
      }
      expect(detector.isSilent, isTrue);
    });

    test('does not detect silence with high amplitude', () {
      for (var i = 0; i < 30; i++) {
        detector.addSample(0.5);
      }
      expect(detector.isSilent, isFalse);
    });

    test('resets silence detection when amplitude exceeds threshold', () {
      // 2 seconds of silence
      for (var i = 0; i < 20; i++) {
        detector.addSample(0.01);
      }
      expect(detector.isSilent, isFalse);

      // Spike in amplitude
      detector.addSample(0.5);

      // 2 more seconds of silence (not 3 total since reset)
      for (var i = 0; i < 20; i++) {
        detector.addSample(0.01);
      }
      expect(detector.isSilent, isFalse);
    });

    test('detects silence after reset and full threshold duration', () {
      // Spike then 3 seconds of silence
      detector.addSample(0.5);
      for (var i = 0; i < 30; i++) {
        detector.addSample(0.01);
      }
      expect(detector.isSilent, isTrue);
    });

    test('reset clears silence state', () {
      for (var i = 0; i < 30; i++) {
        detector.addSample(0.01);
      }
      expect(detector.isSilent, isTrue);

      detector.reset();
      expect(detector.isSilent, isFalse);
    });

    test('amplitude exactly at threshold is not silence', () {
      for (var i = 0; i < 30; i++) {
        detector.addSample(0.05);
      }
      expect(detector.isSilent, isFalse);
    });

    test('custom threshold and duration work', () {
      final custom = SilenceDetector(
        threshold: 0.1,
        requiredDuration: const Duration(seconds: 2),
      );

      // 2 seconds of low amplitude
      for (var i = 0; i < 20; i++) {
        custom.addSample(0.05);
      }
      expect(custom.isSilent, isTrue);
    });
  });
}
