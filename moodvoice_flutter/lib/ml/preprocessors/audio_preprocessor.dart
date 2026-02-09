import 'dart:math';
import 'dart:typed_data';

import 'package:fftea/fftea.dart';

/// Pure Dart MFCC feature extraction for Speech Emotion Recognition (Story 2.2)
/// Pipeline: pre-emphasis → framing → windowing → FFT → mel filterbank → log → DCT
class AudioPreprocessor {
  AudioPreprocessor({
    this.numMfccCoefficients = 13,
    this.numMelFilters = 40,
    this.frameLengthMs = 25,
    this.frameStrideMs = 10,
    this.lowFreq = 300.0,
    this.highFreq = 8000.0,
    this.preEmphasisCoeff = 0.97,
  });

  final int numMfccCoefficients;
  final int numMelFilters;
  final int frameLengthMs;
  final int frameStrideMs;
  final double lowFreq;
  final double highFreq;
  final double preEmphasisCoeff;

  /// Extract MFCC features from raw PCM samples.
  /// Returns a matrix of shape [numFrames, numMfccCoefficients].
  List<List<double>> extractFeatures(List<double> samples, int sampleRate) {
    if (samples.isEmpty) {
      throw ArgumentError('samples must not be empty');
    }
    if (sampleRate <= 0) {
      throw ArgumentError('sampleRate must be positive, got $sampleRate');
    }

    final frameLength = (sampleRate * frameLengthMs) ~/ 1000;
    final frameStride = (sampleRate * frameStrideMs) ~/ 1000;

    if (samples.length < frameLength) {
      throw ArgumentError(
        'Audio too short: ${samples.length} samples, need at least $frameLength '
        'for a ${frameLengthMs}ms frame at ${sampleRate}Hz',
      );
    }

    // Step 1: Pre-emphasis filter
    final emphasized = _preEmphasis(samples);

    // Step 2: Framing
    final frames = _frame(emphasized, frameLength, frameStride);

    // Step 3: FFT size (next power of 2 >= frameLength)
    final fftSize = _nextPowerOf2(frameLength);

    // Step 4: Build mel filterbank (once per configuration)
    final melBank = _buildMelFilterbank(fftSize, sampleRate);

    // Step 5: DCT matrix (once per configuration)
    final dctMatrix = _buildDctMatrix();

    // Step 6: Process each frame
    final mfccMatrix = <List<double>>[];
    final fft = FFT(fftSize);

    for (final frame in frames) {
      // Window the frame (Hanning)
      final windowed = _hanningWindow(frame, fftSize);

      // FFT → power spectrum
      final spectrum = fft.realFft(windowed);
      final powerSpectrum = _powerSpectrum(spectrum, fftSize);

      // Mel filterbank energies
      final melEnergies = _applyMelFilterbank(powerSpectrum, melBank);

      // Log compression
      final logMelEnergies = melEnergies.map(
        (e) => log(max(e, 1e-10)),
      ).toList();

      // DCT → MFCCs
      final mfccs = _applyDct(logMelEnergies, dctMatrix);
      mfccMatrix.add(mfccs);
    }

    return mfccMatrix;
  }

  /// Pre-emphasis filter: y[n] = x[n] - coeff * x[n-1]
  List<double> _preEmphasis(List<double> samples) {
    final result = List<double>.filled(samples.length, 0);
    result[0] = samples[0];
    for (var i = 1; i < samples.length; i++) {
      result[i] = samples[i] - preEmphasisCoeff * samples[i - 1];
    }
    return result;
  }

  /// Split signal into overlapping frames
  List<List<double>> _frame(
    List<double> signal,
    int frameLength,
    int frameStride,
  ) {
    final frames = <List<double>>[];
    var start = 0;
    while (start + frameLength <= signal.length) {
      frames.add(signal.sublist(start, start + frameLength));
      start += frameStride;
    }
    return frames;
  }

  /// Apply Hanning window, zero-pad to fftSize
  Float64List _hanningWindow(List<double> frame, int fftSize) {
    final windowed = Float64List(fftSize);
    final n = frame.length;
    for (var i = 0; i < n; i++) {
      final window = 0.5 * (1 - cos(2 * pi * i / (n - 1)));
      windowed[i] = frame[i] * window;
    }
    // Remaining values are already zero (zero-padded)
    return windowed;
  }

  /// Compute power spectrum from FFT output
  List<double> _powerSpectrum(Float64x2List spectrum, int fftSize) {
    final halfSize = fftSize ~/ 2 + 1;
    final power = List<double>.filled(halfSize, 0);
    for (var i = 0; i < halfSize && i < spectrum.length; i++) {
      final real = spectrum[i].x;
      final imag = spectrum[i].y;
      power[i] = (real * real + imag * imag) / fftSize;
    }
    return power;
  }

  /// Build triangular mel filterbank
  List<List<double>> _buildMelFilterbank(int fftSize, int sampleRate) {
    final halfSize = fftSize ~/ 2 + 1;
    final effectiveHighFreq = min(highFreq, sampleRate / 2.0);

    final melLow = _hzToMel(lowFreq);
    final melHigh = _hzToMel(effectiveHighFreq);

    // Linearly spaced mel points
    final melPoints = List<double>.generate(
      numMelFilters + 2,
      (i) => melLow + i * (melHigh - melLow) / (numMelFilters + 1),
    );

    // Convert back to Hz and then to FFT bin indices
    final hzPoints = melPoints.map(_melToHz).toList();
    final binPoints = hzPoints
        .map((hz) => ((fftSize + 1) * hz / sampleRate).floor())
        .toList();

    // Create triangular filters
    final filterbank = <List<double>>[];
    for (var m = 1; m <= numMelFilters; m++) {
      final filter = List<double>.filled(halfSize, 0);
      final start = binPoints[m - 1];
      final center = binPoints[m];
      final end = binPoints[m + 1];

      for (var k = start; k < center && k < halfSize; k++) {
        if (center > start) {
          filter[k] = (k - start) / (center - start);
        }
      }
      for (var k = center; k < end && k < halfSize; k++) {
        if (end > center) {
          filter[k] = (end - k) / (end - center);
        }
      }
      filterbank.add(filter);
    }
    return filterbank;
  }

  /// Apply mel filterbank to power spectrum
  List<double> _applyMelFilterbank(
    List<double> powerSpectrum,
    List<List<double>> filterbank,
  ) {
    final energies = <double>[];
    for (final filter in filterbank) {
      var energy = 0.0;
      final len = min(powerSpectrum.length, filter.length);
      for (var i = 0; i < len; i++) {
        energy += powerSpectrum[i] * filter[i];
      }
      energies.add(energy);
    }
    return energies;
  }

  /// Build DCT-II matrix for MFCC computation
  List<List<double>> _buildDctMatrix() {
    final matrix = <List<double>>[];
    for (var k = 0; k < numMfccCoefficients; k++) {
      final row = <double>[];
      for (var n = 0; n < numMelFilters; n++) {
        row.add(cos(pi * k * (n + 0.5) / numMelFilters));
      }
      matrix.add(row);
    }
    return matrix;
  }

  /// Apply DCT matrix to log mel energies
  List<double> _applyDct(
    List<double> logMelEnergies,
    List<List<double>> dctMatrix,
  ) {
    final mfccs = <double>[];
    for (final row in dctMatrix) {
      var value = 0.0;
      for (var i = 0; i < logMelEnergies.length; i++) {
        value += row[i] * logMelEnergies[i];
      }
      mfccs.add(value);
    }
    return mfccs;
  }

  /// Convert frequency in Hz to mel scale
  double _hzToMel(double hz) => 2595 * log(1 + hz / 700) / ln10;

  /// Convert mel scale to Hz
  double _melToHz(double mel) => 700 * (pow(10, mel / 2595) - 1);

  /// Next power of 2 >= n
  int _nextPowerOf2(int n) {
    var p = 1;
    while (p < n) {
      p <<= 1;
    }
    return p;
  }
}
