use std::time::Duration;

use base64::Engine;
use base64::engine::general_purpose::STANDARD as BASE64;
use mv_shared::{
    AppError, CheckInSubmissionResult, CloudAnalyzeRequest, CloudEmotionResult,
    ProcessingPreference,
};
use reqwest::Client;

use crate::audio::{AudioBuffer, TARGET_SAMPLE_RATE, encode_pcm_i16_le, wipe_audio_bytes};
use crate::db::EncryptedStore;
use crate::emotion::{
    EmotionDetectionResult, build_check_in_record_localized, calculate_baseline,
};

/// Default Cloud SER request timeout (Story 2.3: 3s target, 4s client timeout).
const CLOUD_TIMEOUT: Duration = Duration::from_secs(4);

/// HTTP client talking to `services/api` (`POST /v1/check-ins/analyze`).
#[derive(Clone)]
pub struct CloudSerClient {
    base_url: String,
    http: Client,
    bearer_token: Option<String>,
}

impl CloudSerClient {
    pub fn new(base_url: impl Into<String>) -> Result<Self, AppError> {
        let http = Client::builder()
            .timeout(CLOUD_TIMEOUT)
            .build()
            .map_err(|e| AppError::Inference(format!("Failed to build HTTP client: {e}")))?;
        Ok(Self {
            base_url: base_url.into().trim_end_matches('/').to_string(),
            http,
            bearer_token: None,
        })
    }

    pub fn with_bearer_token(mut self, token: Option<String>) -> Self {
        self.bearer_token = token;
        self
    }

    /// Sends mono 16 kHz PCM bytes to the Axum Cloud SER endpoint without touching disk.
    /// The local encoded PCM buffer is zeroized immediately after request serialization.
    pub async fn analyze_audio(&self, audio: &AudioBuffer) -> Result<CloudEmotionResult, AppError> {
        if audio.is_expired() {
            return Err(AppError::Audio(
                "Audio buffer expired (>55s retention policy, NFR10). Please record again."
                    .to_string(),
            ));
        }

        let resampled = audio.to_target_sample_rate();
        let mut pcm_bytes = encode_pcm_i16_le(&resampled);
        let audio_base64 = BASE64.encode(&pcm_bytes);
        wipe_audio_bytes(&mut pcm_bytes);

        let payload = CloudAnalyzeRequest {
            audio_base64,
            duration_ms: audio.duration_ms(),
            sample_rate: TARGET_SAMPLE_RATE as u32,
        };

        let url = format!("{}/v1/check-ins/analyze", self.base_url);
        let mut req = self.http.post(&url).json(&payload);
        if let Some(ref token) = self.bearer_token {
            req = req.bearer_auth(token);
        }
        let response = req
            .send()
            .await
            .map_err(|e| AppError::Inference(format!("cloud_network_error: {e}")))?;

        if !response.status().is_success() {
            let status = response.status();
            let body = response.text().await.unwrap_or_default();
            return Err(AppError::Inference(format!(
                "cloud_http_error: HTTP {status} {body}"
            )));
        }

        response
            .json::<CloudEmotionResult>()
            .await
            .map_err(|e| AppError::Inference(format!("cloud_decode_error: {e}")))
    }
}

/// Processes an in-RAM [`AudioBuffer`] using the user's consented preference (English default).
pub async fn process_audio_with_preference(
    store: &EncryptedStore,
    audio: &AudioBuffer,
    cloud_client: Option<&CloudSerClient>,
    force_edge_fallback: bool,
) -> Result<CheckInSubmissionResult, AppError> {
    process_audio_with_preference_localized(store, audio, cloud_client, force_edge_fallback, "en")
        .await
}

/// Processes an in-RAM [`AudioBuffer`] with localized (`"fr"` / `"en"`) Quiet Coach phrasing.
/// Retains the RAM buffer on Cloud failure for immediate Retry or zero-loss Edge Fallback.
pub async fn process_audio_with_preference_localized(
    store: &EncryptedStore,
    audio: &AudioBuffer,
    cloud_client: Option<&CloudSerClient>,
    force_edge_fallback: bool,
    locale: &str,
) -> Result<CheckInSubmissionResult, AppError> {
    let consent = store.latest_consent()?.ok_or_else(|| {
        AppError::ConsentRequired(
            "Explicit biometric voice consent is required before voice analysis (BIPA)".to_string(),
        )
    })?;

    if !force_edge_fallback && consent.processing_preference == ProcessingPreference::Cloud {
        let client = cloud_client.ok_or_else(|| {
            AppError::Inference("cloud_network_error: Cloud API URL not configured".to_string())
        })?;
        let cloud_result = client.analyze_audio(audio).await?;

        let detection = EmotionDetectionResult {
            primary_emotion: cloud_result.primary_emotion,
            confidence: cloud_result.confidence,
            all_emotions: cloud_result.all_emotions,
        };
        let record = build_check_in_record_localized(
            &detection,
            ProcessingPreference::Cloud,
            audio.duration_ms(),
            locale,
        );
        let saved = store.insert_check_in(&record)?;
        let recent = store.recent_check_ins(7)?;
        let baseline = calculate_baseline(saved.readiness_score, &recent);

        return Ok(CheckInSubmissionResult {
            record: saved,
            baseline,
            used_edge_fallback: false,
        });
    }

    let resampled = audio.to_target_sample_rate();
    let mut result = crate::perform_edge_check_in_localized(
        store,
        Some(&resampled),
        TARGET_SAMPLE_RATE,
        audio.duration_ms(),
        locale,
    )?;
    result.used_edge_fallback = force_edge_fallback;
    Ok(result)
}
