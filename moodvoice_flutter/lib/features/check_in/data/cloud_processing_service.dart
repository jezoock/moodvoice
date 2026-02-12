import 'dart:io';
import 'dart:typed_data';

import 'package:moodvoice_client/moodvoice_client.dart';
import 'package:moodvoice_flutter/features/check_in/data/emotion_mapping.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Abstract interface for the cloud check-in API call.
/// Allows testing without a real Serverpod client.
abstract class CloudCheckInApi {
  Future<CloudEmotionResult> analyzeVoice(ByteData audioData, int durationMs);
}

/// Implementation that uses the Serverpod client.
class ServerpodCloudCheckInApi implements CloudCheckInApi {
  ServerpodCloudCheckInApi(this._client);
  final Client _client;

  @override
  Future<CloudEmotionResult> analyzeVoice(
    ByteData audioData,
    int durationMs,
  ) {
    return _client.checkIn.analyzeVoice(audioData, durationMs);
  }
}

/// Client-side cloud processing service (Story 2.3, Task 3).
/// Pipeline: read audio file → ByteData → Serverpod API → map to CheckInResult.
/// Audio file is deleted after upload (NFR10).
class CloudProcessingService {
  CloudProcessingService({required CloudCheckInApi api}) : _api = api;

  final CloudCheckInApi _api;

  /// Process audio file through cloud pipeline.
  /// Reads audio file, sends to server, maps result to CheckInResult.
  /// Deletes local audio file after successful upload (NFR10).
  Future<CheckInResult> processAudio(String audioPath, int durationMs) async {
    // Step 1: Read audio file to ByteData
    final file = File(audioPath);
    final bytes = await file.readAsBytes();
    final byteData = ByteData.sublistView(bytes);

    // Step 2: Delete local audio file immediately after reading (NFR10)
    try {
      await file.delete();
    } on Object {
      // Non-critical: file cleanup failure
    }

    // Step 3: Call server API with timeout
    final cloudResult = await _api
        .analyzeVoice(byteData, durationMs)
        .timeout(const Duration(seconds: 4));

    // Step 4: Map CloudEmotionResult to CheckInResult (Story 2.4: nuance fields)
    return EmotionMapping.createResult(
      emotion: cloudResult.primaryEmotion,
      processingType: 'cloud',
      durationMs: durationMs,
      secondaryEmotions: cloudResult.secondaryEmotions,
      intensity: cloudResult.intensity,
      confidence: cloudResult.confidence,
    );
  }
}
