import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_capture_service.dart';

/// Provider for VoiceCaptureService instance (Story 1.8, Task 2)
/// Override in tests with a mock implementation
final voiceCaptureServiceProvider = Provider<VoiceCaptureService>((ref) {
  final service = VoiceCaptureService();
  ref.onDispose(service.dispose);
  return service;
});
