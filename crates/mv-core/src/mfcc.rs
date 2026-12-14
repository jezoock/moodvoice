use std::f64::consts::PI;

use mv_shared::AppError;
use rustfft::{FftPlanner, num_complex::Complex};

/// Configuration matching MoodVoice's original `AudioPreprocessor` parameters (Story 2.2).
#[derive(Debug, Clone, Copy)]
pub struct MfccConfig {
    pub num_mfcc_coefficients: usize,
    pub num_mel_filters: usize,
    pub frame_length_ms: usize,
    pub frame_stride_ms: usize,
    pub low_freq: f64,
    pub high_freq: f64,
    pub pre_emphasis_coeff: f64,
}

impl Default for MfccConfig {
    fn default() -> Self {
        Self {
            num_mfcc_coefficients: 13,
            num_mel_filters: 40,
            frame_length_ms: 25,
            frame_stride_ms: 10,
            low_freq: 300.0,
            high_freq: 8000.0,
            pre_emphasis_coeff: 0.97,
        }
    }
}

/// Pure-Rust MFCC feature extractor using `rustfft`.
/// Pipeline: pre-emphasis -> framing -> Hanning window -> FFT -> mel filterbank -> log -> DCT-II.
pub struct MfccExtractor {
    config: MfccConfig,
}

impl MfccExtractor {
    pub fn new(config: MfccConfig) -> Self {
        Self { config }
    }

    /// Extracts an MFCC matrix of shape `[num_frames][num_mfcc_coefficients]` from normalized mono PCM `[-1.0, 1.0]`.
    pub fn extract_features(
        &self,
        samples: &[f64],
        sample_rate: usize,
    ) -> Result<Vec<Vec<f64>>, AppError> {
        if samples.is_empty() {
            return Err(AppError::Audio("Audio samples must not be empty".to_string()));
        }
        if sample_rate == 0 {
            return Err(AppError::Audio("Sample rate must be positive".to_string()));
        }

        let frame_length = (sample_rate * self.config.frame_length_ms) / 1000;
        let frame_stride = (sample_rate * self.config.frame_stride_ms) / 1000;

        if frame_length == 0 || frame_stride == 0 {
            return Err(AppError::Audio(
                "Invalid frame length or stride for sample rate".to_string(),
            ));
        }
        if samples.len() < frame_length {
            return Err(AppError::Audio(format!(
                "Audio too short: {} samples, need at least {} for a {}ms frame at {}Hz",
                samples.len(),
                frame_length,
                self.config.frame_length_ms,
                sample_rate
            )));
        }

        // Step 1: Pre-emphasis filter: y[n] = x[n] - coeff * x[n-1]
        let mut emphasized = vec![0.0; samples.len()];
        emphasized[0] = samples[0];
        for i in 1..samples.len() {
            emphasized[i] = samples[i] - self.config.pre_emphasis_coeff * samples[i - 1];
        }

        // Step 2: FFT size (next power of 2 >= frame_length)
        let fft_size = frame_length.next_power_of_two();
        let half_size = fft_size / 2 + 1;

        let mel_bank = self.build_mel_filterbank(fft_size, sample_rate);
        let dct_matrix = self.build_dct_matrix();
        let window: Vec<f64> = (0..frame_length)
            .map(|i| 0.5 * (1.0 - (2.0 * PI * i as f64 / (frame_length - 1) as f64).cos()))
            .collect();

        let mut planner = FftPlanner::<f64>::new();
        let fft = planner.plan_fft_forward(fft_size);

        let mut mfcc_matrix = Vec::new();
        let mut buffer = vec![Complex::new(0.0, 0.0); fft_size];
        let mut power_spectrum = vec![0.0; half_size];
        let mut log_mel = vec![0.0; self.config.num_mel_filters];

        let mut start = 0;
        while start + frame_length <= emphasized.len() {
            for i in 0..frame_length {
                buffer[i] = Complex::new(emphasized[start + i] * window[i], 0.0);
            }
            for item in &mut buffer[frame_length..fft_size] {
                *item = Complex::new(0.0, 0.0);
            }

            fft.process(&mut buffer);

            for (i, p) in power_spectrum.iter_mut().enumerate() {
                let c = buffer[i];
                *p = (c.re * c.re + c.im * c.im) / fft_size as f64;
            }

            for (m, filter) in mel_bank.iter().enumerate() {
                let energy: f64 = power_spectrum
                    .iter()
                    .zip(filter.iter())
                    .map(|(p, f)| p * f)
                    .sum();
                log_mel[m] = energy.max(1e-10).ln();
            }

            let mut coeffs = Vec::with_capacity(self.config.num_mfcc_coefficients);
            for row in &dct_matrix {
                let val: f64 = row.iter().zip(log_mel.iter()).map(|(a, b)| a * b).sum();
                coeffs.push(val);
            }
            mfcc_matrix.push(coeffs);

            start += frame_stride;
        }

        Ok(mfcc_matrix)
    }

    fn build_mel_filterbank(&self, fft_size: usize, sample_rate: usize) -> Vec<Vec<f64>> {
        let half_size = fft_size / 2 + 1;
        let effective_high = self.config.high_freq.min(sample_rate as f64 / 2.0);
        let mel_low = hz_to_mel(self.config.low_freq);
        let mel_high = hz_to_mel(effective_high);
        let filters = self.config.num_mel_filters;

        let bin_points: Vec<usize> = (0..=filters + 1)
            .map(|i| {
                let mel = mel_low + (i as f64) * (mel_high - mel_low) / ((filters + 1) as f64);
                let hz = mel_to_hz(mel);
                (((fft_size + 1) as f64) * hz / (sample_rate as f64)).floor() as usize
            })
            .collect();

        let mut bank = Vec::with_capacity(filters);
        for m in 1..=filters {
            let mut filter = vec![0.0; half_size];
            let start = bin_points[m - 1];
            let center = bin_points[m];
            let end = bin_points[m + 1];

            if center > start {
                for (k, val) in filter.iter_mut().enumerate().take(center.min(half_size)).skip(start) {
                    *val = (k - start) as f64 / (center - start) as f64;
                }
            }
            if end > center {
                for (k, val) in filter.iter_mut().enumerate().take(end.min(half_size)).skip(center) {
                    *val = (end - k) as f64 / (end - center) as f64;
                }
            }
            bank.push(filter);
        }
        bank
    }

    fn build_dct_matrix(&self) -> Vec<Vec<f64>> {
        let filters = self.config.num_mel_filters;
        (0..self.config.num_mfcc_coefficients)
            .map(|k| {
                (0..filters)
                    .map(|n| (PI * (k as f64) * (n as f64 + 0.5) / (filters as f64)).cos())
                    .collect()
            })
            .collect()
    }
}

fn hz_to_mel(hz: f64) -> f64 {
    2595.0 * (1.0 + hz / 700.0).log10()
}

fn mel_to_hz(mel: f64) -> f64 {
    700.0 * (10.0_f64.powf(mel / 2595.0) - 1.0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extracts_expected_frame_and_coefficient_dimensions() {
        let sample_rate = 16_000;
        let samples: Vec<f64> = (0..sample_rate)
            .map(|i| (2.0 * PI * 440.0 * (i as f64) / (sample_rate as f64)).sin() * 0.5)
            .collect();

        let extractor = MfccExtractor::new(MfccConfig::default());
        let mfcc = extractor
            .extract_features(&samples, sample_rate)
            .expect("mfcc extraction");

        // 1.0s at 25ms frame / 10ms stride -> 98 frames, 13 coefficients each
        assert_eq!(mfcc.len(), 98);
        assert_eq!(mfcc[0].len(), 13);
        assert!(mfcc.iter().flatten().all(|v| v.is_finite()));
    }

    #[test]
    fn rejects_empty_or_too_short_audio() {
        let extractor = MfccExtractor::new(MfccConfig::default());
        assert!(extractor.extract_features(&[], 16_000).is_err());
        assert!(extractor.extract_features(&[0.1; 100], 16_000).is_err());
    }
}
