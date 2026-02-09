/// Abstract interface for converting audio files to raw PCM samples (Story 2.2)
/// Implementations handle platform-specific audio decoding.
/// Returns a tuple of (samples, sampleRate) where samples are normalized to [-1.0, 1.0].
abstract class AudioConverter {
  /// Convert an audio file to raw PCM float samples.
  /// Returns (samples, sampleRate) where samples are mono, normalized [-1.0, 1.0].
  Future<(List<double>, int)> convertToPcm(String filePath);
}
