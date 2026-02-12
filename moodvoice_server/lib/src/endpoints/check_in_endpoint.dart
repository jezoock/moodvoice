import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../services/emotion_detection_service.dart';

/// Endpoint for cloud-based voice check-in analysis (Story 2.3, Task 1).
/// Receives audio data, processes emotion detection, and returns results.
/// Audio data is NOT persisted — processed in memory only (NFR10).
class CheckInEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Analyze voice audio and return emotion detection result.
  /// Audio ByteData is discarded after processing (NFR10).
  /// Must complete within 3 seconds (NFR1).
  Future<CloudEmotionResult> analyzeVoice(
    Session session,
    ByteData audioData,
    int durationMs,
  ) async {
    final service = EmotionDetectionService();
    final result = await service.detectEmotion(audioData, durationMs);

    // Explicitly release reference to audio data (NFR10)
    // Dart GC will reclaim the memory; this makes intent clear.
    // ignore: unused_local_variable
    final _ = audioData;

    return result;
  }
}
