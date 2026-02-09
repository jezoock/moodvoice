import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';

/// Provider for VoiceProcessingService instance (Story 1.8, Task 3)
/// Override in tests with a mock/seeded implementation
final voiceProcessingServiceProvider = Provider<VoiceProcessingService>((ref) {
  return VoiceProcessingService();
});
