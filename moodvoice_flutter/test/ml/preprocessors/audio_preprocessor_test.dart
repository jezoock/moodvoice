import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/ml/preprocessors/audio_preprocessor.dart';

void main() {
  late AudioPreprocessor preprocessor;

  setUp(() {
    preprocessor = AudioPreprocessor();
  });

  group('AudioPreprocessor', () {
    test('extractFeatures returns non-empty MFCC matrix', () {
      // 1 second of 16kHz silence
      final samples = List<double>.filled(16000, 0);
      final features = preprocessor.extractFeatures(samples, 16000);
      expect(features, isNotEmpty);
    });

    test('each frame has 13 MFCC coefficients', () {
      final samples = List<double>.filled(16000, 0);
      final features = preprocessor.extractFeatures(samples, 16000);
      for (final frame in features) {
        expect(frame.length, equals(13));
      }
    });

    test('frame count matches expected for given audio length', () {
      // 1 second at 16kHz, 25ms frame, 10ms stride
      // Expected frames: (16000 - 400) / 160 + 1 = 98 (approximately)
      final samples = List<double>.filled(16000, 0);
      final features = preprocessor.extractFeatures(samples, 16000);
      // Should be roughly 98 frames for 1 second of 16kHz audio
      expect(features.length, greaterThan(90));
      expect(features.length, lessThan(110));
    });

    test('longer audio produces more frames', () {
      final short = List<double>.filled(16000, 0); // 1 second
      final long = List<double>.filled(32000, 0); // 2 seconds
      final shortFeatures = preprocessor.extractFeatures(short, 16000);
      final longFeatures = preprocessor.extractFeatures(long, 16000);
      expect(longFeatures.length, greaterThan(shortFeatures.length));
    });

    test('returns finite MFCC values for sine wave input', () {
      // Generate a 440Hz sine wave at 16kHz for 1 second
      final samples = List<double>.generate(
        16000,
        (i) => sin(2 * pi * 440 * i / 16000),
      );
      final features = preprocessor.extractFeatures(samples, 16000);
      for (final frame in features) {
        for (final coeff in frame) {
          expect(coeff.isFinite, isTrue, reason: 'MFCC coefficient must be finite');
        }
      }
    });

    test('handles different sample rates', () {
      // 1 second at 44100 Hz
      final samples = List<double>.filled(44100, 0);
      final features = preprocessor.extractFeatures(samples, 44100);
      expect(features, isNotEmpty);
      for (final frame in features) {
        expect(frame.length, equals(13));
      }
    });

    test('throws on empty input', () {
      expect(
        () => preprocessor.extractFeatures(<double>[], 16000),
        throwsArgumentError,
      );
    });

    test('throws on zero sample rate', () {
      final samples = List<double>.filled(16000, 0);
      expect(
        () => preprocessor.extractFeatures(samples, 0),
        throwsArgumentError,
      );
    });

    test('pre-emphasis filter modifies signal', () {
      // A constant signal should become near-zero after pre-emphasis
      final constant = List<double>.filled(16000, 0.5);
      final sine = List<double>.generate(
        16000,
        (i) => sin(2 * pi * 440 * i / 16000),
      );
      // Both should produce valid features
      final constantFeatures = preprocessor.extractFeatures(constant, 16000);
      final sineFeatures = preprocessor.extractFeatures(sine, 16000);
      // Features should differ since inputs differ
      expect(constantFeatures[0], isNot(equals(sineFeatures[0])));
    });

    test('MFCC values are reasonable magnitude', () {
      // Generate white noise
      final random = Random(42);
      final samples = List<double>.generate(
        16000,
        (_) => random.nextDouble() * 2 - 1,
      );
      final features = preprocessor.extractFeatures(samples, 16000);
      for (final frame in features) {
        for (final coeff in frame) {
          // MFCCs should typically be in a reasonable range
          expect(
            coeff.abs(),
            lessThan(1000),
            reason: 'MFCC values should be in reasonable range',
          );
        }
      }
    });

    test('audio shorter than one frame throws', () {
      // Less than 25ms at 16kHz = less than 400 samples
      final samples = List<double>.filled(100, 0);
      expect(
        () => preprocessor.extractFeatures(samples, 16000),
        throwsArgumentError,
      );
    });

    test('numMfccCoefficients defaults to 13', () {
      expect(preprocessor.numMfccCoefficients, equals(13));
    });
  });
}
