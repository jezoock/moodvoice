import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_converter.dart';

void main() {
  group('AudioConverter', () {
    test('AudioConverter is abstract with convertToPcm method', () {
      // Verify the interface exists and can be implemented
      final converter = _TestAudioConverter();
      expect(converter, isA<AudioConverter>());
    });

    test('convertToPcm returns samples and sample rate', () async {
      final converter = _TestAudioConverter();
      final (samples, sampleRate) = await converter.convertToPcm('/test.m4a');
      expect(samples, isNotEmpty);
      expect(sampleRate, greaterThan(0));
    });

    test('returned samples are normalized to [-1.0, 1.0]', () async {
      final converter = _TestAudioConverter();
      final (samples, _) = await converter.convertToPcm('/test.m4a');
      for (final sample in samples) {
        expect(sample, greaterThanOrEqualTo(-1.0));
        expect(sample, lessThanOrEqualTo(1.0));
      }
    });

    test('returned sample rate matches expected value', () async {
      final converter = _TestAudioConverter(sampleRate: 44100);
      final (_, sampleRate) = await converter.convertToPcm('/test.m4a');
      expect(sampleRate, equals(44100));
    });

    test('throws on invalid file path', () async {
      final converter = _FailingAudioConverter();
      expect(
        () => converter.convertToPcm('/nonexistent.m4a'),
        throwsException,
      );
    });
  });
}

/// Test implementation of AudioConverter for unit testing
class _TestAudioConverter implements AudioConverter {
  _TestAudioConverter({this.sampleRate = 16000});

  final int sampleRate;

  @override
  Future<(List<double>, int)> convertToPcm(String filePath) async {
    // Return 1 second of silence at the configured sample rate
    final samples = List<double>.filled(sampleRate, 0);
    return (samples, sampleRate);
  }
}

/// Test implementation that always fails
class _FailingAudioConverter implements AudioConverter {
  @override
  Future<(List<double>, int)> convertToPcm(String filePath) async {
    throw Exception('File not found: $filePath');
  }
}
