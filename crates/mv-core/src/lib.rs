pub mod audio;
pub mod cloud;
pub mod crisis;
pub mod crypto;
pub mod db;
pub mod emotion;
pub mod hotlines;
pub mod keystore;
pub mod mfcc;
pub mod notifications;
pub mod patterns;
pub mod sync;

use std::path::Path;
use std::time::Instant;

use mv_shared::{
    AppError, CheckInSubmissionResult, PocStatusReport, ProcessingPreference,
};

pub use audio::{
    AudioBuffer, MAX_AUDIO_RETENTION, SilenceDetector, TARGET_SAMPLE_RATE, decode_pcm_i16_le,
    encode_pcm_i16_le, resample_mono, rms_amplitude, wipe_audio_bytes,
};
pub use cloud::{
    CloudSerClient, process_audio_with_preference, process_audio_with_preference_localized,
};
pub use crisis::{
    assess_crisis_state, assess_crisis_state_localized, professional_resources,
    professional_resources_localized,
};
pub use crypto::{decrypt_trusted_circle, encrypt_trusted_circle, hash_pin, verify_pin};
pub use db::{CloudSession, EncryptedStore};
pub use emotion::{
    EmotionDetectionResult, EmotionDetector, TractEmotionDetector, calculate_baseline,
    generate_coach_response, generate_coach_response_localized,
};
pub use hotlines::crisis_hotlines;
pub use keystore::{KeyProvider, MemoryKeyProvider, OsKeyProvider, VaultKeys};
pub use mfcc::{MfccConfig, MfccExtractor};
pub use notifications::{
    build_widget_snapshot, evaluate_notification, evaluate_notification_localized,
    is_within_quiet_hours, write_widget_snapshot_file,
};
pub use patterns::{analyze_pattern_intelligence, analyze_pattern_intelligence_localized};
pub use sync::CloudSyncClient;

/// Synthesizes a short 16 kHz harmonic sample when running guided demo / desktop preview check-in
/// without a live hardware microphone available.
pub fn synthesize_demo_voice_pcm(sample_rate: usize, duration_ms: u32, pitch_hz: f64) -> Vec<f64> {
    let clamped_ms = duration_ms.clamp(400, 5_000) as usize;
    let total_samples = (sample_rate * clamped_ms) / 1000;
    (0..total_samples)
        .map(|i| {
            let t = i as f64 / sample_rate as f64;
            0.35 * (2.0 * std::f64::consts::PI * pitch_hz * t).sin()
                + 0.18 * (2.0 * std::f64::consts::PI * (pitch_hz * 2.8) * t).sin()
                + 0.08 * (2.0 * std::f64::consts::PI * (pitch_hz * 6.5) * t).sin()
        })
        .collect()
}

/// Runs a consent-gated on-device voice check-in (MFCC -> tract-onnx -> SQLCipher + baseline)
/// with English Quiet Coach copy.
pub fn perform_edge_check_in(
    store: &EncryptedStore,
    pcm_samples: Option<&[f64]>,
    sample_rate: usize,
    duration_ms: u32,
) -> Result<CheckInSubmissionResult, AppError> {
    perform_edge_check_in_localized(store, pcm_samples, sample_rate, duration_ms, "en")
}

/// Runs a consent-gated on-device voice check-in with Quiet Coach text localized in FR/EN.
pub fn perform_edge_check_in_localized(
    store: &EncryptedStore,
    pcm_samples: Option<&[f64]>,
    sample_rate: usize,
    duration_ms: u32,
    locale: &str,
) -> Result<CheckInSubmissionResult, AppError> {
    if store.latest_consent()?.is_none() {
        return Err(AppError::ConsentRequired(
            "Explicit biometric voice consent is required before voice analysis (BIPA)".to_string(),
        ));
    }

    let owned_demo;
    let samples: &[f64] = match pcm_samples {
        Some(slice) if !slice.is_empty() => slice,
        _ => {
            owned_demo = synthesize_demo_voice_pcm(sample_rate, duration_ms.max(1000), 185.0);
            &owned_demo
        }
    };

    let mfcc = MfccExtractor::new(MfccConfig::default()).extract_features(samples, sample_rate)?;
    let detector = TractEmotionDetector::new()?;
    let detection = detector.detect_emotion(&mfcc)?;

    let record = emotion::build_check_in_record_localized(
        &detection,
        ProcessingPreference::Edge,
        duration_ms.max(400),
        locale,
    );
    let saved = store.insert_check_in(&record)?;
    let recent = store.recent_check_ins(7)?;
    let baseline = calculate_baseline(saved.readiness_score, &recent);

    Ok(CheckInSubmissionResult {
        record: saved,
        baseline,
        used_edge_fallback: false,
    })
}

/// Runs the Phase 0 technical proof-of-concept end-to-end inside Rust:
/// 1. Opens/verifies an AES-256 SQLCipher encrypted database (rejects wrong key)
/// 2. Extracts MFCC features from synthetic voice PCM via `rustfft`
/// 3. Runs a real `tract-core` neural network forward pass (pure Rust, iOS/Android ready)
/// 4. Persists the resulting check-in into SQLCipher and computes readiness/tone/coach text
pub fn run_poc_pipeline(db_path: &Path, db_key: &str) -> Result<PocStatusReport, AppError> {
    let store = EncryptedStore::open(db_path, db_key)?;
    let sqlcipher_verified = EncryptedStore::verify_rejects_wrong_key(db_path, "wrong-key-check");

    let sample_rate = 16_000usize;
    let samples = synthesize_demo_voice_pcm(sample_rate, 1200, 180.0);

    let extractor = MfccExtractor::new(MfccConfig::default());
    let mfcc = extractor.extract_features(&samples, sample_rate)?;
    let mfcc_frames = mfcc.len() as u32;
    let mfcc_coefficients = mfcc.first().map_or(0, |r| r.len() as u32);

    let detector = TractEmotionDetector::new()?;
    let started = Instant::now();
    let detection = detector.detect_emotion(&mfcc)?;
    let ml_inference_ms = started.elapsed().as_millis() as u32;

    let record = emotion::build_check_in_record(&detection, ProcessingPreference::Edge, 1200);
    let saved = store.insert_check_in(&record)?;

    Ok(PocStatusReport {
        sqlcipher_verified,
        mfcc_frames,
        mfcc_coefficients,
        ml_inference_ms,
        ml_engine: format!("tract-onnx ({})", detector.model_source()),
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

    #[test]
    fn edge_check_in_blocks_without_bipa_consent_and_succeeds_after() {
        let store = EncryptedStore::open_in_memory("test-key").expect("mem db");
        let err = perform_edge_check_in(&store, None, 16_000, 1000).unwrap_err();
        assert!(matches!(err, AppError::ConsentRequired(_)));

        store
            .save_consent(ProcessingPreference::Edge)
            .expect("grant consent");
        let result = perform_edge_check_in(&store, None, 16_000, 1200).expect("check-in ok");
        assert!((1..=10).contains(&result.record.readiness_score));
        assert_eq!(result.baseline.sample_count, 1);
        assert!(!result.used_edge_fallback);

        let fr_result =
            perform_edge_check_in_localized(&store, None, 16_000, 1200, "fr").expect("fr ok");
        assert!(fr_result.record.coach_response.starts_with("J'entends"));
    }
}
