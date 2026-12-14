pub mod crypto;
pub mod db;
pub mod emotion;
pub mod mfcc;

use std::path::Path;
use std::time::Instant;

use mv_shared::{AppError, PocStatusReport, ProcessingPreference};

pub use crypto::{decrypt_trusted_circle, encrypt_trusted_circle, hash_pin, verify_pin};
pub use db::EncryptedStore;
pub use emotion::{
    EmotionDetectionResult, EmotionDetector, TractEmotionDetector, calculate_baseline,
    generate_coach_response,
};
pub use mfcc::{MfccConfig, MfccExtractor};

/// Runs the Phase 0 technical proof-of-concept end-to-end inside Rust:
/// 1. Opens/verifies an AES-256 SQLCipher encrypted database (rejects wrong key)
/// 2. Extracts MFCC features from synthetic voice PCM via `rustfft`
/// 3. Runs a real `tract-core` neural network forward pass (pure Rust, iOS/Android ready)
/// 4. Persists the resulting check-in into SQLCipher and computes readiness/tone/coach text
pub fn run_poc_pipeline(db_path: &Path, db_key: &str) -> Result<PocStatusReport, AppError> {
    // 1. SQLCipher verification
    let store = EncryptedStore::open(db_path, db_key)?;
    let sqlcipher_verified = EncryptedStore::verify_rejects_wrong_key(db_path, "wrong-key-check");

    // 2. Synthesize 1.2s of 16 kHz voice-like harmonic signal and extract MFCCs
    let sample_rate = 16_000usize;
    let duration_samples = (sample_rate * 12) / 10;
    let samples: Vec<f64> = (0..duration_samples)
        .map(|i| {
            let t = i as f64 / sample_rate as f64;
            0.35 * (2.0 * std::f64::consts::PI * 180.0 * t).sin()
                + 0.18 * (2.0 * std::f64::consts::PI * 520.0 * t).sin()
                + 0.08 * (2.0 * std::f64::consts::PI * 1240.0 * t).sin()
        })
        .collect();

    let extractor = MfccExtractor::new(MfccConfig::default());
    let mfcc = extractor.extract_features(&samples, sample_rate)?;
    let mfcc_frames = mfcc.len() as u32;
    let mfcc_coefficients = mfcc.first().map_or(0, |r| r.len() as u32);

    // 3. Run pure-Rust tract-core tensor inference
    let detector = TractEmotionDetector::new()?;
    let started = Instant::now();
    let detection = detector.detect_emotion(&mfcc)?;
    let ml_inference_ms = started.elapsed().as_millis() as u32;

    // 4. Compute score, tone, coach message, and persist encrypted check-in
    let record = emotion::build_check_in_record(&detection, ProcessingPreference::Edge, 1200);
    let saved = store.insert_check_in(&record)?;

    Ok(PocStatusReport {
        sqlcipher_verified,
        mfcc_frames,
        mfcc_coefficients,
        ml_inference_ms,
        ml_engine: "tract-core (pure Rust)".to_string(),
        detected_emotion: saved.emotion_detected,
        readiness_score: saved.readiness_score,
        tone_level: saved.tone_level,
        coach_response: saved.coach_response,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use tempfile::tempdir;

    #[test]
    fn end_to_end_poc_pipeline_succeeds_with_sqlcipher_mfcc_and_tract() {
        let dir = tempdir().expect("tempdir");
        let db_path = dir.path().join("poc.db");
        let report = run_poc_pipeline(&db_path, "poc-secret-key").expect("poc pipeline");

        assert!(report.sqlcipher_verified);
        assert_eq!(report.mfcc_frames, 118);
        assert_eq!(report.mfcc_coefficients, 13);
        assert!(report.ml_inference_ms < 2000);
        assert!((1..=10).contains(&report.readiness_score));
        assert!(report.coach_response.starts_with("I'm hearing"));
    }
}

