use std::sync::Arc;
use std::time::Instant;

use axum::extract::State;
use axum::http::StatusCode;
use axum::routing::{get, post};
use axum::{Json, Router};
use base64::Engine;
use base64::engine::general_purpose::STANDARD as BASE64;
use mv_core::emotion::{EmotionDetector, TractEmotionDetector, extract_secondary_emotions};
use mv_core::mfcc::{MfccConfig, MfccExtractor};
use mv_shared::{AppError, CloudAnalyzeRequest, CloudEmotionResult, EmotionalIntensity};
use serde::Serialize;
use tower_http::cors::CorsLayer;
use tower_http::trace::TraceLayer;

#[derive(Clone)]
pub struct ApiState {
    detector: Arc<TractEmotionDetector>,
}

impl ApiState {
    pub fn new() -> Result<Self, AppError> {
        Ok(Self {
            detector: Arc::new(TractEmotionDetector::new()?),
        })
    }
}

#[derive(Serialize)]
struct HealthResponse {
    status: &'static str,
    service: &'static str,
    version: &'static str,
}

pub fn build_router(state: ApiState) -> Router {
    Router::new()
        .route("/health", get(health))
        .route("/v1/check-ins/analyze", post(analyze_voice))
        .layer(CorsLayer::permissive())
        .layer(TraceLayer::new_for_http())
        .with_state(state)
}

async fn health() -> Json<HealthResponse> {
    Json(HealthResponse {
        status: "ok",
        service: "moodvoice-api",
        version: env!("CARGO_PKG_VERSION"),
    })
}

/// Cloud Speech Emotion Recognition endpoint (Story 2.3 / NFR10).
/// Decodes base64 16-bit PCM in memory, extracts MFCCs, runs SER, and drops audio immediately.
async fn analyze_voice(
    State(state): State<ApiState>,
    Json(payload): Json<CloudAnalyzeRequest>,
) -> Result<Json<CloudEmotionResult>, (StatusCode, Json<AppError>)> {
    let started = Instant::now();

    let raw_bytes = BASE64
        .decode(&payload.audio_base64)
        .map_err(|e| (StatusCode::BAD_REQUEST, Json(AppError::Audio(format!("Invalid base64: {e}")))))?;

    if raw_bytes.len() < 2 || raw_bytes.len() % 2 != 0 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(AppError::Audio("Expected 16-bit little-endian PCM bytes".to_string())),
        ));
    }

    let samples: Vec<f64> = raw_bytes
        .as_chunks::<2>()
        .0
        .iter()
        .map(|chunk| {
            let pcm = i16::from_le_bytes(*chunk);
            f64::from(pcm) / f64::from(i16::MAX)
        })
        .collect();
    // Explicitly drop raw audio bytes before inference (NFR10: never persisted)
    drop(raw_bytes);

    let sample_rate = payload.sample_rate.max(8_000) as usize;
    let mfcc = MfccExtractor::new(MfccConfig::default())
        .extract_features(&samples, sample_rate)
        .map_err(|e| (StatusCode::BAD_REQUEST, Json(e)))?;
    drop(samples);

    let detection = state
        .detector
        .detect_emotion(&mfcc)
        .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, Json(e)))?;

    let secondary =
        extract_secondary_emotions(&detection.all_emotions, detection.primary_emotion);
    let intensity = EmotionalIntensity::from_confidence(detection.confidence);

    Ok(Json(CloudEmotionResult {
        primary_emotion: detection.primary_emotion,
        confidence: detection.confidence,
        all_emotions: detection.all_emotions,
        processing_time_ms: started.elapsed().as_millis() as u32,
        secondary_emotions: secondary,
        intensity,
    }))
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::body::Body;
    use axum::http::Request;
    use http_body_util::BodyExt;
    use std::f64::consts::PI;
    use tower::ServiceExt;

    #[tokio::test]
    async fn health_endpoint_returns_ok() {
        let app = build_router(ApiState::new().expect("api state"));
        let res = app
            .oneshot(Request::builder().uri("/health").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(res.status(), StatusCode::OK);
    }

    #[tokio::test]
    async fn analyze_voice_processes_pcm_in_memory_and_returns_typed_result() {
        let app = build_router(ApiState::new().expect("api state"));
        let sample_rate = 16_000usize;
        let mut pcm_bytes = Vec::with_capacity(sample_rate);
        for i in 0..(sample_rate / 2) {
            let s = (0.4 * (2.0 * PI * 240.0 * i as f64 / sample_rate as f64).sin()
                * f64::from(i16::MAX)) as i16;
            pcm_bytes.extend_from_slice(&s.to_le_bytes());
        }

        let req_payload = CloudAnalyzeRequest {
            audio_base64: BASE64.encode(pcm_bytes),
            duration_ms: 500,
            sample_rate: sample_rate as u32,
        };

        let res = app
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/v1/check-ins/analyze")
                    .header("content-type", "application/json")
                    .body(Body::from(serde_json::to_vec(&req_payload).unwrap()))
                    .unwrap(),
            )
            .await
            .unwrap();

        assert_eq!(res.status(), StatusCode::OK);
        let body = res.into_body().collect().await.unwrap().to_bytes();
        let parsed: CloudEmotionResult = serde_json::from_slice(&body).unwrap();
        assert_eq!(parsed.all_emotions.len(), 10);
        assert!(parsed.processing_time_ms < 3000);
    }

    #[tokio::test]
    async fn mv_core_cloud_client_roundtrip_and_zero_loss_edge_fallback() {
        let app = build_router(ApiState::new().expect("api state"));
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let server_handle = tokio::spawn(async move {
            axum::serve(listener, app).await.unwrap();
        });

        let store = mv_core::EncryptedStore::open_in_memory("test-key").expect("mem db");
        store
            .save_consent(mv_shared::ProcessingPreference::Cloud)
            .expect("cloud consent");

        // Capture a real 48 kHz mono audio buffer (tests automatic downsampling to 16 kHz)
        let pcm_48k = mv_core::synthesize_demo_voice_pcm(48_000, 1000, 210.0);
        let audio = mv_core::AudioBuffer::new(pcm_48k, 48_000, 1000).expect("audio buffer");

        // 1. Cloud happy path against live Axum server
        let cloud_ok = mv_core::CloudSerClient::new(format!("http://{addr}")).expect("client");
        let cloud_res =
            mv_core::process_audio_with_preference(&store, &audio, Some(&cloud_ok), false)
                .await
                .expect("cloud check-in");
        assert_eq!(
            cloud_res.record.processing_type,
            mv_shared::ProcessingPreference::Cloud
        );
        assert!(!cloud_res.used_edge_fallback);

        // 2. Unreachable Cloud server -> error preserves RAM AudioBuffer -> immediate Edge Fallback succeeds!
        let cloud_dead =
            mv_core::CloudSerClient::new("http://127.0.0.1:1").expect("dead client");
        let err = mv_core::process_audio_with_preference(&store, &audio, Some(&cloud_dead), false)
            .await
            .unwrap_err();
        assert!(err.to_string().contains("cloud_network_error"));

        let fallback_res =
            mv_core::process_audio_with_preference(&store, &audio, Some(&cloud_dead), true)
                .await
                .expect("edge fallback succeeds with preserved buffer");
        assert_eq!(
            fallback_res.record.processing_type,
            mv_shared::ProcessingPreference::Edge
        );
        assert!(fallback_res.used_edge_fallback);
        assert_eq!(fallback_res.baseline.sample_count, 2);

        server_handle.abort();
    }
}
