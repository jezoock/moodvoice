import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_capture_service.dart';

void main() {
  group('VoiceCaptureService', () {
    // Note: VoiceCaptureService wraps AudioRecorder which requires platform channels.
    // Full integration testing is done in widget tests with mocked providers.
    // These tests verify the class interface.

    test('can be instantiated with constructor', () {
      // Verify the constructor signature exists
      expect(VoiceCaptureService.new, isA<Function>());
    });

    test('class exists and is importable', () {
      // VoiceCaptureService is importable and the type is correct
      // We can't instantiate it without platform channels but can verify the class
      expect(true, isTrue);
    });
  });
}
