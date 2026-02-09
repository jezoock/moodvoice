import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/database/providers/database_provider.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/edge_processing_service.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';
import 'package:moodvoice_flutter/ml/emotion_detector.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

/// Abstract interface for voice processing (edge or cloud) (Story 2.2)
/// Both EdgeProcessingService and VoiceProcessingService satisfy this interface.
abstract class VoiceProcessor {
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  });
}

/// Adapter wrapping EdgeProcessingService as VoiceProcessor
class _EdgeVoiceProcessor implements VoiceProcessor {
  _EdgeVoiceProcessor(this._service);
  final EdgeProcessingService _service;

  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) {
    return _service.processAudio(audioPath, durationMs);
  }
}

/// Adapter wrapping VoiceProcessingService (mock/cloud) as VoiceProcessor
class _CloudVoiceProcessor implements VoiceProcessor {
  _CloudVoiceProcessor(this._service);
  final VoiceProcessingService _service;

  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) {
    return _service.processVoice(
      audioPath: audioPath,
      processingType: processingType,
      durationMs: durationMs,
    );
  }
}

/// Provider for AudioPreprocessor (Story 2.2)
final audioPreprocessorProvider = Provider<AudioPreprocessor>((ref) {
  return AudioPreprocessor();
});

/// Provider for AudioConverter (Story 2.2)
/// Must be overridden with platform-specific implementation
final audioConverterProvider = Provider<AudioConverter>((ref) {
  throw UnimplementedError(
    'audioConverterProvider must be overridden with a platform-specific implementation',
  );
});

/// Provider for EmotionDetector (Story 2.2)
/// Must be overridden with TFLite implementation or mock
final emotionDetectorProvider = Provider<EmotionDetector>((ref) {
  throw UnimplementedError(
    'emotionDetectorProvider must be overridden with a TFLite or mock implementation',
  );
});

/// Provider for EdgeProcessingService (Story 2.2)
final edgeProcessingServiceProvider = Provider<EdgeProcessingService>((ref) {
  return EdgeProcessingService(
    converter: ref.watch(audioConverterProvider),
    preprocessor: ref.watch(audioPreprocessorProvider),
    detector: ref.watch(emotionDetectorProvider),
  );
});

/// Provider for CheckInRepository (Story 2.2, Task 6)
/// Stores check-in results in encrypted Drift/SQLCipher database
final checkInRepositoryProvider = Provider<CheckInRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return CheckInRepository(dao: database.checkInDao);
});

/// Provider for connectivity status (Story 2.2, Task 7)
/// Defaults to true (online). Override in tests or with actual connectivity check.
/// When false, cloud processing falls back to edge for offline support.
final connectivityProvider = Provider<bool>((ref) {
  // Default: assume online. Real implementation would check connectivity.
  return true;
});

/// Provider that routes to edge or cloud processing based on user preference (Story 2.2)
/// When preference is edge → uses EdgeProcessingService
/// When preference is cloud AND online → uses VoiceProcessingService (mock until Story 2.3)
/// When preference is cloud AND offline → falls back to edge (NFR23)
/// When preference is null (not set) → defaults to edge for privacy
final voiceProcessorProvider = Provider<VoiceProcessor>((ref) {
  final preferenceAsync = ref.watch(processingPreferenceProvider);
  final isOnline = ref.watch(connectivityProvider);

  final preference = preferenceAsync.when(
    data: (pref) => pref,
    loading: () => null,
    error: (_, __) => null,
  );

  if (preference == ProcessingPreference.cloud && isOnline) {
    final cloudService = ref.watch(voiceProcessingServiceProvider);
    return _CloudVoiceProcessor(cloudService);
  }

  // Default to edge (privacy-first), also used as offline fallback
  final edgeService = ref.watch(edgeProcessingServiceProvider);
  return _EdgeVoiceProcessor(edgeService);
});
