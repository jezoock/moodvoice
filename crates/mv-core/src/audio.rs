use std::time::{Duration, Instant};

use mv_shared::AppError;
use zeroize::Zeroize;

/// Maximum lifetime a captured voice buffer may remain in RAM before forced wipe (NFR10: < 60s).
pub const MAX_AUDIO_RETENTION: Duration = Duration::from_secs(55);

/// Target mono sample rate expected by MFCC & SER pipelines.
pub const TARGET_SAMPLE_RATE: usize = 16_000;

/// In-memory mono PCM audio buffer that securely wipes its samples on Drop (NFR10).
/// Voice recordings are never written to disk.
#[derive(Debug)]
pub struct AudioBuffer {
    samples: Vec<f64>,
    sample_rate: usize,
    duration_ms: u32,
    captured_at: Instant,
}

impl AudioBuffer {
    pub fn new(samples: Vec<f64>, sample_rate: usize, duration_ms: u32) -> Result<Self, AppError> {
        if samples.is_empty() {
            return Err(AppError::Audio("Captured audio buffer is empty".to_string()));
        }
        if sample_rate < 8_000 {
            return Err(AppError::Audio(format!(
                "Unsupported sample rate {sample_rate} Hz (minimum 8000 Hz)"
            )));
        }
        Ok(Self {
            samples,
            sample_rate,
            duration_ms: duration_ms.max(400),
            captured_at: Instant::now(),
        })
    }

    pub fn samples(&self) -> &[f64] {
        &self.samples
    }

    pub fn sample_rate(&self) -> usize {
        self.sample_rate
    }

    pub fn duration_ms(&self) -> u32 {
        self.duration_ms
    }

    pub fn is_expired(&self) -> bool {
        self.captured_at.elapsed() >= MAX_AUDIO_RETENTION
    }

    /// Returns a resampled 16 kHz mono buffer suitable for MFCC & Cloud SER.
    pub fn to_target_sample_rate(&self) -> Vec<f64> {
        resample_mono(&self.samples, self.sample_rate, TARGET_SAMPLE_RATE)
    }
}

impl Drop for AudioBuffer {
    fn drop(&mut self) {
        // Explicitly overwrite audio PCM samples in memory before freeing (NFR10).
        self.samples.fill(0.0);
        self.samples.clear();
    }
}

/// Computes normalized RMS amplitude in `[0.0, 1.0]` for live waveform & silence detection.
pub fn rms_amplitude(samples: &[f64]) -> f64 {
    if samples.is_empty() {
        return 0.0;
    }
    let sum_sq: f64 = samples.iter().map(|s| s * s).sum();
    let rms = (sum_sq / samples.len() as f64).sqrt();
    // Apply gentle perceptual gain curve so natural speech fills [0.15, 0.95] cleanly.
    (rms * 3.2).clamp(0.0, 1.0)
}

/// Linearly resamples mono PCM samples from `from_rate` to `to_rate`.
pub fn resample_mono(samples: &[f64], from_rate: usize, to_rate: usize) -> Vec<f64> {
    if samples.is_empty() || from_rate == 0 || to_rate == 0 || from_rate == to_rate {
        return samples.to_vec();
    }
    let ratio = from_rate as f64 / to_rate as f64;
    let out_len = ((samples.len() as f64) / ratio).floor() as usize;
    if out_len == 0 {
        return Vec::new();
    }

    let mut output = Vec::with_capacity(out_len);
    for i in 0..out_len {
        let src_pos = i as f64 * ratio;
        let idx = src_pos.floor() as usize;
        let frac = src_pos - idx as f64;
        let a = samples[idx.min(samples.len() - 1)];
        let b = samples[(idx + 1).min(samples.len() - 1)];
        output.push(a + (b - a) * frac);
    }
    output
}

/// Encodes normalized mono PCM `[-1.0, 1.0]` into 16-bit little-endian PCM bytes for Cloud SER.
pub fn encode_pcm_i16_le(samples: &[f64]) -> Vec<u8> {
    let mut bytes = Vec::with_capacity(samples.len() * 2);
    for &s in samples {
        let clamped = s.clamp(-1.0, 1.0);
        let quantized = (clamped * f64::from(i16::MAX)).round() as i16;
        bytes.extend_from_slice(&quantized.to_le_bytes());
    }
    bytes
}

/// Decodes 16-bit little-endian PCM bytes into normalized `[-1.0, 1.0]` samples.
pub fn decode_pcm_i16_le(bytes: &[u8]) -> Result<Vec<f64>, AppError> {
    if bytes.len() < 2 || !bytes.len().is_multiple_of(2) {
        return Err(AppError::Audio(
            "Expected non-empty even-length 16-bit PCM byte slice".to_string(),
        ));
    }
    Ok(bytes
        .as_chunks::<2>()
        .0
        .iter()
        .map(|chunk| f64::from(i16::from_le_bytes(*chunk)) / f64::from(i16::MAX))
        .collect())
}

/// Securely zeroizes a raw PCM byte vector after upload or error.
pub fn wipe_audio_bytes(bytes: &mut Vec<u8>) {
    bytes.zeroize();
    bytes.clear();
}

/// Detects sustained silence during recording (Story 2.1).
/// Triggers gently after `silence_threshold_samples` consecutive low-amplitude readings
/// (e.g., 25 readings at ~120ms = ~3 seconds of quiet).
#[derive(Debug, Clone)]
pub struct SilenceDetector {
    amplitude_threshold: f64,
    required_quiet_ticks: usize,
    consecutive_quiet_ticks: usize,
    heard_speech: bool,
}

impl Default for SilenceDetector {
    fn default() -> Self {
        Self::new(0.06, 25)
    }
}

impl SilenceDetector {
    pub fn new(amplitude_threshold: f64, required_quiet_ticks: usize) -> Self {
        Self {
            amplitude_threshold,
            required_quiet_ticks: required_quiet_ticks.max(1),
            consecutive_quiet_ticks: 0,
            heard_speech: false,
        }
    }

    pub fn push_amplitude(&mut self, amplitude: f64) {
        if amplitude < self.amplitude_threshold {
            self.consecutive_quiet_ticks = self.consecutive_quiet_ticks.saturating_add(1);
        } else {
            self.consecutive_quiet_ticks = 0;
            self.heard_speech = true;
        }
    }

    pub fn is_silent(&self) -> bool {
        self.consecutive_quiet_ticks >= self.required_quiet_ticks
    }

    pub fn heard_speech(&self) -> bool {
        self.heard_speech
    }

    pub fn reset(&mut self) {
        self.consecutive_quiet_ticks = 0;
        self.heard_speech = false;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn resample_downsamples_48khz_to_16khz() {
        let input: Vec<f64> = (0..48_000)
            .map(|i| (2.0 * std::f64::consts::PI * 300.0 * i as f64 / 48_000.0).sin())
            .collect();
        let out = resample_mono(&input, 48_000, 16_000);
        assert_eq!(out.len(), 16_000);
        assert!(rms_amplitude(&out) > 0.5);
    }

    #[test]
    fn pcm_i16_encode_decode_roundtrip_and_wipe() {
        let samples = vec![-1.0, -0.5, 0.0, 0.5, 1.0];
        let mut bytes = encode_pcm_i16_le(&samples);
        let decoded = decode_pcm_i16_le(&bytes).expect("decode");
        assert_eq!(decoded.len(), samples.len());
        for (a, b) in samples.iter().zip(decoded.iter()) {
            assert!((a - b).abs() < 0.001);
        }
        wipe_audio_bytes(&mut bytes);
        assert!(bytes.is_empty());
    }

    #[test]
    fn silence_detector_triggers_after_sustained_quiet_and_resets_on_speech() {
        let mut detector = SilenceDetector::new(0.08, 3);
        detector.push_amplitude(0.01);
        detector.push_amplitude(0.02);
        assert!(!detector.is_silent());
        detector.push_amplitude(0.01);
        assert!(detector.is_silent());

        detector.push_amplitude(0.45);
        assert!(!detector.is_silent());
        assert!(detector.heard_speech());
    }
}
