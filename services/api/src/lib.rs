pub mod auth;
pub mod providers;
pub mod rate_limit;
pub mod store;

use std::sync::Arc;
use std::time::{Duration, Instant};

use axum::extract::{FromRequestParts, Query, State};
use axum::http::request::Parts;
use axum::http::{HeaderMap, StatusCode, header};
use axum::routing::{delete, get, post};
use axum::{Json, Router};
use base64::Engine;
use base64::engine::general_purpose::STANDARD as BASE64;
use chrono::Utc;
use mv_core::emotion::{EmotionDetector, TractEmotionDetector, extract_secondary_emotions};
use mv_core::mfcc::{MfccConfig, MfccExtractor};
use mv_shared::{
    AppError, AuthTokensResponse, CloudAnalyzeRequest, CloudEmotionResult, CrisisAuditEntry,
    CrisisHotline, EmotionalIntensity, LoginRequest, NotificationCategory, ProcessingPreference,
    PushTokenRegistration, RefreshTokenRequest, RegisterRequest, SyncPushRequest, SyncResponse,
    TrustedCircleAlertRequest, TrustedCircleAlertResult,
};
use serde::{Deserialize, Serialize};
use tower_http::cors::CorsLayer;
use tower_http::trace::TraceLayer;
use uuid::Uuid;

use crate::auth::{
    JwtClaims, JwtConfig, generate_refresh_token, hash_password, hash_refresh_token,
    normalize_email, verify_password,
};
use crate::providers::{
    PushConfig, PushDispatchRequest, PushDispatchSummary, PushDispatcher, SmsConfig, SmsDispatcher,
};
use crate::rate_limit::RateLimiter;
use crate::store::{ApiRepository, InMemoryRepository, PgRepository};

#[derive(Clone)]
pub struct ApiState {
    detector: Arc<TractEmotionDetector>,
    repo: Arc<dyn ApiRepository>,
    jwt: JwtConfig,
    auth_limiter: RateLimiter,
    ser_limiter: RateLimiter,
    sms_dispatcher: SmsDispatcher,
    push_dispatcher: PushDispatcher,
    require_auth_for_ser: bool,
}

impl ApiState {
    /// Creates an in-memory API state (for unit tests and zero-dependency local dev).
    pub fn new() -> Result<Self, AppError> {
        Ok(Self {
            detector: Arc::new(TractEmotionDetector::new()?),
            repo: Arc::new(InMemoryRepository::default()),
            jwt: JwtConfig::from_env(),
            auth_limiter: RateLimiter::new(30, Duration::from_secs(60)),
            ser_limiter: RateLimiter::new(60, Duration::from_secs(60)),
            sms_dispatcher: SmsDispatcher::new(SmsConfig::default()),
            push_dispatcher: PushDispatcher::new(PushConfig::default()),
            require_auth_for_ser: false,
        })
    }

    /// Connects to PostgreSQL when `DATABASE_URL` is configured, otherwise falls back to in-memory.
    pub async fn from_env() -> Result<Self, AppError> {
        let repo: Arc<dyn ApiRepository> = match std::env::var("DATABASE_URL") {
            Ok(url) if !url.trim().is_empty() => {
                tracing::info!("Connecting to PostgreSQL and running SQLx migrations...");
                Arc::new(PgRepository::connect_and_migrate(&url).await?)
            }
            _ => {
                tracing::warn!(
                    "DATABASE_URL not set; running moodvoice-api with in-memory repository"
                );
                Arc::new(InMemoryRepository::default())
            }
        };
        let require_auth_for_ser = std::env::var("REQUIRE_AUTH_FOR_SER")
            .ok()
            .is_some_and(|v| v == "1" || v.eq_ignore_ascii_case("true"));

        Ok(Self {
            detector: Arc::new(TractEmotionDetector::new()?),
            repo,
            jwt: JwtConfig::from_env(),
            auth_limiter: RateLimiter::new(30, Duration::from_secs(60)),
            ser_limiter: RateLimiter::new(60, Duration::from_secs(60)),
            sms_dispatcher: SmsDispatcher::from_env(),
            push_dispatcher: PushDispatcher::from_env(),
            require_auth_for_ser,
        })
    }

    pub fn with_require_auth_for_ser(mut self, required: bool) -> Self {
        self.require_auth_for_ser = required;
        self
    }

    pub fn with_rate_limits(mut self, auth_max: usize, ser_max: usize) -> Self {
        self.auth_limiter = RateLimiter::new(auth_max, Duration::from_secs(60));
        self.ser_limiter = RateLimiter::new(ser_max, Duration::from_secs(60));
        self
    }

    pub fn with_sms_config(mut self, config: SmsConfig) -> Self {
        self.sms_dispatcher = SmsDispatcher::new(config);
        self
    }

    pub fn with_push_config(mut self, config: PushConfig) -> Self {
        self.push_dispatcher = PushDispatcher::new(config);
        self
    }

    pub fn backend_name(&self) -> &'static str {
        self.repo.backend_name()
    }
}

type ApiResult<T> = Result<Json<T>, (StatusCode, Json<AppError>)>;

fn map_error(err: AppError) -> (StatusCode, Json<AppError>) {
    let status = match &err {
        AppError::Validation(_) | AppError::Audio(_) => StatusCode::BAD_REQUEST,
        AppError::Auth(_) => StatusCode::UNAUTHORIZED,
        AppError::ConsentRequired(_) => StatusCode::FORBIDDEN,
        AppError::RateLimited(_) => StatusCode::TOO_MANY_REQUESTS,
        AppError::Network(_) => StatusCode::BAD_GATEWAY,
        AppError::Storage(_) | AppError::Inference(_) => StatusCode::INTERNAL_SERVER_ERROR,
    };
    (status, Json(err))
}

/// Authenticated user extracted from `Authorization: Bearer <jwt>`.
pub struct AuthUser(pub JwtClaims);

impl FromRequestParts<ApiState> for AuthUser {
    type Rejection = (StatusCode, Json<AppError>);

    async fn from_request_parts(
        parts: &mut Parts,
        state: &ApiState,
    ) -> Result<Self, Self::Rejection> {
        let token = extract_bearer_token(&parts.headers).ok_or_else(|| {
            map_error(AppError::Auth(
                "Missing Authorization Bearer token".to_string(),
            ))
        })?;
        let claims = state.jwt.verify_access_token(token).map_err(map_error)?;
        Ok(AuthUser(claims))
    }
}

fn extract_bearer_token(headers: &HeaderMap) -> Option<&str> {
    let raw = headers.get(header::AUTHORIZATION)?.to_str().ok()?;
    raw.strip_prefix("Bearer ").map(str::trim)
}

fn rate_limit_key(headers: &HeaderMap, fallback: &str) -> String {
    headers
        .get("x-forwarded-for")
        .and_then(|v| v.to_str().ok())
        .and_then(|s| s.split(',').next())
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .unwrap_or(fallback)
        .to_string()
}

#[derive(Serialize)]
struct HealthResponse {
    status: &'static str,
    service: &'static str,
    version: &'static str,
    storage: &'static str,
    ml_model: String,
}

#[derive(Deserialize)]
struct HotlinesQuery {
    country: Option<String>,
}

pub fn build_router(state: ApiState) -> Router {
    Router::new()
        .route("/health", get(health))
        .route("/v1/auth/register", post(register))
        .route("/v1/auth/login", post(login))
        .route("/v1/auth/refresh", post(refresh_tokens))
        .route("/v1/auth/logout", post(logout))
        .route("/v1/sync", post(sync_data))
        .route("/v1/hotlines", get(get_hotlines))
        .route("/v1/devices/push-token", post(register_push_token))
        .route("/v1/notifications/dispatch", post(dispatch_push_notification))
        .route("/v1/crisis/notify", post(notify_trusted_circle))
        .route("/v1/account", delete(delete_account))
        .route("/v1/check-ins/analyze", post(analyze_voice))
        .layer(CorsLayer::permissive())
        .layer(TraceLayer::new_for_http())
        .with_state(state)
}

async fn health(State(state): State<ApiState>) -> Json<HealthResponse> {
    Json(HealthResponse {
        status: "ok",
        service: "moodvoice-api",
        version: env!("CARGO_PKG_VERSION"),
        storage: state.backend_name(),
        ml_model: state.detector.model_source().to_string(),
    })
}

async fn register(
    State(state): State<ApiState>,
    headers: HeaderMap,
    Json(payload): Json<RegisterRequest>,
) -> ApiResult<AuthTokensResponse> {
    let key = rate_limit_key(&headers, &payload.email);
    if !state.auth_limiter.check(&key) {
        return Err(map_error(AppError::RateLimited(
            "Too many authentication attempts. Please try again in a minute.".to_string(),
        )));
    }

    let email = normalize_email(&payload.email).map_err(map_error)?;
    let password_hash = hash_password(&payload.password).map_err(map_error)?;
    let user_id = Uuid::new_v4();
    let user = state
        .repo
        .create_user(user_id, &email, &password_hash)
        .await
        .map_err(map_error)?;

    issue_token_pair(&state, user.id, &user.email, &payload.device_name).await
}

async fn login(
    State(state): State<ApiState>,
    headers: HeaderMap,
    Json(payload): Json<LoginRequest>,
) -> ApiResult<AuthTokensResponse> {
    let key = rate_limit_key(&headers, &payload.email);
    if !state.auth_limiter.check(&key) {
        return Err(map_error(AppError::RateLimited(
            "Too many login attempts. Please try again in a minute.".to_string(),
        )));
    }

    let email = normalize_email(&payload.email).map_err(map_error)?;
    let user = state
        .repo
        .find_user_by_email(&email)
        .await
        .map_err(map_error)?
        .ok_or_else(|| map_error(AppError::Auth("Invalid email or password".to_string())))?;

    if !verify_password(&payload.password, &user.password_hash).map_err(map_error)? {
        return Err(map_error(AppError::Auth(
            "Invalid email or password".to_string(),
        )));
    }

    issue_token_pair(&state, user.id, &user.email, &payload.device_name).await
}

async fn refresh_tokens(
    State(state): State<ApiState>,
    headers: HeaderMap,
    Json(payload): Json<RefreshTokenRequest>,
) -> ApiResult<AuthTokensResponse> {
    let key = rate_limit_key(&headers, "refresh");
    if !state.auth_limiter.check(&key) {
        return Err(map_error(AppError::RateLimited(
            "Too many refresh attempts.".to_string(),
        )));
    }

    let digest = hash_refresh_token(&payload.refresh_token);
    let record = state
        .repo
        .consume_refresh_token(&digest)
        .await
        .map_err(map_error)?
        .ok_or_else(|| {
            map_error(AppError::Auth(
                "Refresh token invalid or already used".to_string(),
            ))
        })?;

    if record.expires_at <= Utc::now() {
        return Err(map_error(AppError::Auth(
            "Refresh token expired. Please sign in again.".to_string(),
        )));
    }

    let user = state
        .repo
        .find_user_by_id(record.user_id)
        .await
        .map_err(map_error)?
        .ok_or_else(|| map_error(AppError::Auth("User account no longer exists".to_string())))?;

    issue_token_pair(&state, user.id, &user.email, &record.device_name).await
}

async fn logout(
    State(state): State<ApiState>,
    Json(payload): Json<RefreshTokenRequest>,
) -> Result<StatusCode, (StatusCode, Json<AppError>)> {
    let digest = hash_refresh_token(&payload.refresh_token);
    state
        .repo
        .revoke_refresh_token(&digest)
        .await
        .map_err(map_error)?;
    Ok(StatusCode::NO_CONTENT)
}

async fn issue_token_pair(
    state: &ApiState,
    user_id: Uuid,
    email: &str,
    device_name: &str,
) -> ApiResult<AuthTokensResponse> {
    let (access_token, access_expires_at) = state
        .jwt
        .issue_access_token(user_id, email)
        .map_err(map_error)?;
    let (refresh_token, digest, refresh_expires_at) = generate_refresh_token();
    let device = if device_name.trim().is_empty() {
        "MoodVoice Device"
    } else {
        device_name.trim()
    };

    state
        .repo
        .save_refresh_token(&digest, user_id, device, refresh_expires_at)
        .await
        .map_err(map_error)?;

    Ok(Json(AuthTokensResponse {
        user_id,
        email: email.to_string(),
        access_token,
        refresh_token,
        access_expires_at,
        refresh_expires_at,
    }))
}

/// Cross-device bidirectional sync endpoint (Story 7.6).
/// - Check-ins: append-only deduplicated by `client_uuid` (zero conflict / zero loss)
/// - Consents: immutable BIPA audit trail
/// - Preferences: server-wins keyed by latest `updated_at` timestamp
async fn sync_data(
    State(state): State<ApiState>,
    AuthUser(claims): AuthUser,
    Json(payload): Json<SyncPushRequest>,
) -> ApiResult<SyncResponse> {
    let latest_consent = state
        .repo
        .record_consents(claims.sub, &payload.device_id, &payload.consents)
        .await
        .map_err(map_error)?;

    let accepted_check_ins = state
        .repo
        .upsert_check_ins(claims.sub, &payload.check_ins)
        .await
        .map_err(map_error)?;

    let server_preferences = state
        .repo
        .merge_preferences(claims.sub, payload.preference_update.as_ref())
        .await
        .map_err(map_error)?;

    let check_ins = state
        .repo
        .list_check_ins(claims.sub, payload.since)
        .await
        .map_err(map_error)?;

    Ok(Json(SyncResponse {
        synced_at: Utc::now(),
        accepted_check_ins,
        check_ins,
        latest_consent,
        server_preferences,
    }))
}

/// Crisis hotlines endpoint for refreshing local offline cache when online (Story 7.7).
async fn get_hotlines(Query(query): Query<HotlinesQuery>) -> Json<Vec<CrisisHotline>> {
    Json(mv_core::crisis_hotlines(query.country.as_deref()))
}

/// Registers an APNs / FCM / desktop push token for scheduled reminders & critical alerts (NFR37).
async fn register_push_token(
    State(state): State<ApiState>,
    AuthUser(claims): AuthUser,
    Json(payload): Json<PushTokenRegistration>,
) -> Result<StatusCode, (StatusCode, Json<AppError>)> {
    if payload.token.trim().is_empty() || payload.device_id.trim().is_empty() {
        return Err(map_error(AppError::Validation(
            "deviceId and push token are required".to_string(),
        )));
    }
    state
        .repo
        .save_push_token(claims.sub, &payload)
        .await
        .map_err(map_error)?;
    Ok(StatusCode::NO_CONTENT)
}

/// Dispatches remote Quiet Coach or Crisis Safety push notifications to all registered devices
/// for the authenticated user via APNs HTTP/2 (iOS Critical Alerts) and FCM HTTP v1 (Android).
async fn dispatch_push_notification(
    State(state): State<ApiState>,
    AuthUser(claims): AuthUser,
    Json(payload): Json<PushDispatchRequest>,
) -> ApiResult<PushDispatchSummary> {
    if payload.title.trim().is_empty() || payload.body.trim().is_empty() {
        return Err(map_error(AppError::Validation(
            "Notification title and body are required".to_string(),
        )));
    }
    let devices = state
        .repo
        .list_push_tokens(claims.sub)
        .await
        .map_err(map_error)?;
    let summary = state
        .push_dispatcher
        .dispatch_to_devices(&devices, &payload)
        .await;
    Ok(Json(summary))
}

/// Redundant Trusted Circle crisis notification dispatcher (Story 4.6).
/// Routes alerts via real Twilio REST API with automatic MessageBird HTTP failover,
/// and also triggers a high-priority Critical Alert push to the user's own registered devices.
async fn notify_trusted_circle(
    State(state): State<ApiState>,
    AuthUser(claims): AuthUser,
    Json(payload): Json<TrustedCircleAlertRequest>,
) -> ApiResult<TrustedCircleAlertResult> {
    if !payload.user_confirmed {
        return Err(map_error(AppError::Validation(
            "Explicit user confirmation is required before alerting Trusted Circle".to_string(),
        )));
    }
    if payload.contacts.is_empty() {
        return Err(map_error(AppError::Validation(
            "At least one Trusted Circle contact is required".to_string(),
        )));
    }

    let sms_outcome = state
        .sms_dispatcher
        .send_crisis_alerts(&payload.contacts, &payload.message)
        .await;

    let mut channels = sms_outcome.delivered_channels;

    // Also push a Crisis Safety confirmation to the user's registered devices if any exist
    if let Ok(devices) = state.repo.list_push_tokens(claims.sub).await
        && !devices.is_empty()
    {
        let push_summary = state
            .push_dispatcher
            .dispatch_to_devices(
                &devices,
                &PushDispatchRequest {
                    category: NotificationCategory::CrisisCheckIn,
                    title: "Trusted Circle Alerted".to_string(),
                    body: "Your support alert was sent. Crisis hotlines remain one tap away."
                        .to_string(),
                    deep_link: "moodvoice://crisis".to_string(),
                },
            )
            .await;
        for ch in push_summary.channels {
            if !channels.contains(&ch) {
                channels.push(ch);
            }
        }
    }

    tracing::warn!(
        user_id = %claims.sub,
        severity = payload.severity.as_str(),
        sent_count = sms_outcome.sent_count,
        failed_count = sms_outcome.failed_count,
        fallback_manual_sms = sms_outcome.fallback_manual_sms,
        "Trusted Circle crisis alert dispatched"
    );

    let details = if sms_outcome.fallback_manual_sms && sms_outcome.sent_count == 0 {
        "All configured SMS gateways failed — manual 1-tap SMS fallback signaled.".to_string()
    } else {
        format!(
            "Dispatched alert to {} contact(s) via {}",
            sms_outcome.sent_count,
            channels.join(", ")
        )
    };

    Ok(Json(TrustedCircleAlertResult {
        sent_count: sms_outcome.sent_count,
        delivered_channels: channels,
        fallback_manual_sms: sms_outcome.fallback_manual_sms,
        audit_entry: CrisisAuditEntry {
            id: 0,
            event_type: "trusted_circle_notified".to_string(),
            severity: payload.severity,
            details,
            timestamp: Utc::now(),
        },
    }))
}

/// GDPR / BIPA Right to Erasure endpoint deleting the user and cascading all synced data (Story 5.3).
async fn delete_account(
    State(state): State<ApiState>,
    AuthUser(claims): AuthUser,
) -> Result<StatusCode, (StatusCode, Json<AppError>)> {
    state
        .repo
        .delete_user(claims.sub)
        .await
        .map_err(map_error)?;
    tracing::info!(user_id = %claims.sub, "Cloud account and all synced records permanently deleted");
    Ok(StatusCode::NO_CONTENT)
}

/// Cloud Speech Emotion Recognition endpoint (Story 2.3 / NFR10).
/// Validates server-side BIPA Cloud consent when authenticated, processes PCM strictly in RAM,
/// and drops audio immediately before inference completes.
async fn analyze_voice(
    State(state): State<ApiState>,
    headers: HeaderMap,
    Json(payload): Json<CloudAnalyzeRequest>,
) -> ApiResult<CloudEmotionResult> {
    let started = Instant::now();

    let caller_key = if let Some(token) = extract_bearer_token(&headers) {
        let claims = state.jwt.verify_access_token(token).map_err(map_error)?;
        // Enforce server-side BIPA consent audit for authenticated cloud users
        let latest = state
            .repo
            .latest_consent(claims.sub)
            .await
            .map_err(map_error)?;
        let cloud_allowed = latest
            .as_ref()
            .is_some_and(|c| c.processing_preference == ProcessingPreference::Cloud);
        if !cloud_allowed {
            return Err(map_error(AppError::ConsentRequired(
                "Cloud biometric voice consent has not been synced or is set to Edge-only (BIPA)"
                    .to_string(),
            )));
        }
        claims.sub.to_string()
    } else if state.require_auth_for_ser {
        return Err(map_error(AppError::Auth(
            "Authentication required for Cloud SER".to_string(),
        )));
    } else {
        rate_limit_key(&headers, "anonymous-ser")
    };

    if !state.ser_limiter.check(&caller_key) {
        return Err(map_error(AppError::RateLimited(
            "Cloud voice analysis rate limit exceeded. Falling back to Edge processing."
                .to_string(),
        )));
    }

    let raw_bytes = BASE64
        .decode(&payload.audio_base64)
        .map_err(|e| map_error(AppError::Audio(format!("Invalid base64: {e}"))))?;

    if raw_bytes.len() < 2 || raw_bytes.len() % 2 != 0 {
        return Err(map_error(AppError::Audio(
            "Expected 16-bit little-endian PCM bytes".to_string(),
        )));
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
        .map_err(map_error)?;
    drop(samples);

    let detection = state
        .detector
        .detect_emotion(&mfcc)
        .map_err(map_error)?;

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

        let pcm_48k = mv_core::synthesize_demo_voice_pcm(48_000, 1000, 210.0);
        let audio = mv_core::AudioBuffer::new(pcm_48k, 48_000, 1000).expect("audio buffer");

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

    #[tokio::test]
    async fn jwt_auth_rotation_rate_limit_and_server_bipa_consent_gate() {
        let state = ApiState::new()
            .expect("api state")
            .with_require_auth_for_ser(true)
            .with_rate_limits(20, 2);
        let app = build_router(state);

        // 1. Register user
        let reg_res = app
            .clone()
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/v1/auth/register")
                    .header("content-type", "application/json")
                    .body(Body::from(
                        serde_json::to_vec(&RegisterRequest {
                            email: "maya@moodvoice.app".to_string(),
                            password: "strong-password-123".to_string(),
                            device_name: "iPhone 16".to_string(),
                        })
                        .unwrap(),
                    ))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(reg_res.status(), StatusCode::OK);
        let tokens: AuthTokensResponse =
            serde_json::from_slice(&reg_res.into_body().collect().await.unwrap().to_bytes())
                .unwrap();
        // NFR12: access token strictly <= 1 hour
        let ttl = (tokens.access_expires_at - Utc::now()).num_seconds();
        assert!(ttl > 3500 && ttl <= 3600);

        // 2. Refresh token rotates (second use of old refresh token fails)
        let ref_res = app
            .clone()
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/v1/auth/refresh")
                    .header("content-type", "application/json")
                    .body(Body::from(
                        serde_json::to_vec(&RefreshTokenRequest {
                            refresh_token: tokens.refresh_token.clone(),
                        })
                        .unwrap(),
                    ))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(ref_res.status(), StatusCode::OK);
        let rotated: AuthTokensResponse =
            serde_json::from_slice(&ref_res.into_body().collect().await.unwrap().to_bytes())
                .unwrap();

        let replay_res = app
            .clone()
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/v1/auth/refresh")
                    .header("content-type", "application/json")
                    .body(Body::from(
                        serde_json::to_vec(&RefreshTokenRequest {
                            refresh_token: tokens.refresh_token,
                        })
                        .unwrap(),
                    ))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(replay_res.status(), StatusCode::UNAUTHORIZED);

        // 3. Cloud SER rejects authenticated user without Cloud consent (BIPA 403)
        let pcm = mv_core::encode_pcm_i16_le(&mv_core::synthesize_demo_voice_pcm(16_000, 500, 200.0));
        let analyze_body = serde_json::to_vec(&CloudAnalyzeRequest {
            audio_base64: BASE64.encode(pcm),
            duration_ms: 500,
            sample_rate: 16_000,
        })
        .unwrap();

        let denied = app
            .clone()
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/v1/check-ins/analyze")
                    .header("content-type", "application/json")
                    .header("authorization", format!("Bearer {}", rotated.access_token))
                    .body(Body::from(analyze_body.clone()))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(denied.status(), StatusCode::FORBIDDEN);

        // 4. Sync Cloud consent -> SER succeeds twice, then 3rd call hits 429 rate limit
        let sync_res = app
            .clone()
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/v1/sync")
                    .header("content-type", "application/json")
                    .header("authorization", format!("Bearer {}", rotated.access_token))
                    .body(Body::from(
                        serde_json::to_vec(&SyncPushRequest {
                            device_id: "iphone-16".to_string(),
                            check_ins: vec![],
                            consents: vec![mv_shared::SyncConsentEvent {
                                processing_preference: ProcessingPreference::Cloud,
                                granted_at: Utc::now(),
                                version: 1,
                            }],
                            preference_update: None,
                            since: None,
                        })
                        .unwrap(),
                    ))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(sync_res.status(), StatusCode::OK);

        for expected in [StatusCode::OK, StatusCode::OK, StatusCode::TOO_MANY_REQUESTS] {
            let res = app
                .clone()
                .oneshot(
                    Request::builder()
                        .method("POST")
                        .uri("/v1/check-ins/analyze")
                        .header("content-type", "application/json")
                        .header("authorization", format!("Bearer {}", rotated.access_token))
                        .body(Body::from(analyze_body.clone()))
                        .unwrap(),
                )
                .await
                .unwrap();
            assert_eq!(res.status(), expected);
        }
    }

    #[tokio::test]
    async fn multi_device_offline_check_ins_converge_across_mobile_and_desktop() {
        let app = build_router(
            ApiState::new()
                .expect("api state")
                .with_require_auth_for_ser(true),
        );
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let server_handle = tokio::spawn(async move {
            axum::serve(listener, app).await.unwrap();
        });
        let base_url = format!("http://{addr}");

        // Device A (Mobile): records offline check-in & Cloud consent before ever signing in
        let mobile_db = mv_core::EncryptedStore::open_in_memory("mobile-key").expect("mobile db");
        mobile_db
            .save_consent(ProcessingPreference::Cloud)
            .expect("mobile consent");
        mobile_db
            .save_research_consent(true)
            .expect("mobile research opt-in");
        let mobile_ci =
            mv_core::perform_edge_check_in(&mobile_db, None, 16_000, 1200).expect("mobile ci");
        assert!(mobile_db.pending_sync_count().unwrap() >= 2);

        let client = mv_core::CloudSyncClient::new(&base_url).expect("sync client");
        let mobile_status = client
            .register(
                &mobile_db,
                "alex@moodvoice.app",
                "secure-passphrase-2026",
                "iPhone 16 Pro",
            )
            .await
            .expect("mobile register + initial sync");
        assert!(mobile_status.is_online);
        assert!(mobile_status.is_signed_in);
        assert_eq!(mobile_status.pending_count, 0);

        // Device B (Desktop): works offline first with its own Edge check-in, then signs in
        let desktop_db =
            mv_core::EncryptedStore::open_in_memory("desktop-key").expect("desktop db");
        desktop_db
            .save_consent(ProcessingPreference::Edge)
            .expect("desktop consent");
        let desktop_ci =
            mv_core::perform_edge_check_in(&desktop_db, None, 16_000, 1400).expect("desktop ci");

        let desktop_status = client
            .login(
                &desktop_db,
                "alex@moodvoice.app",
                "secure-passphrase-2026",
                "MacBook Air",
            )
            .await
            .expect("desktop login + bidirectional sync");
        assert_eq!(desktop_status.pending_count, 0);
        assert_eq!(desktop_db.check_ins_within_days(7).unwrap().len(), 2);

        // Device A syncs again -> both devices hold BOTH check-ins AND server-wins converged
        // preference to Desktop's newer Edge choice!
        client
            .sync_now(&mobile_db)
            .await
            .expect("mobile follow-up sync");
        let mobile_all = mobile_db.check_ins_within_days(7).unwrap();
        let desktop_all = desktop_db.check_ins_within_days(7).unwrap();
        assert_eq!(mobile_all.len(), 2);
        assert_eq!(desktop_all.len(), 2);
        assert!(mobile_all.iter().any(|c| c.client_uuid == desktop_ci.record.client_uuid));
        assert!(desktop_all.iter().any(|c| c.client_uuid == mobile_ci.record.client_uuid));
        assert_eq!(
            mobile_db
                .latest_consent()
                .unwrap()
                .map(|c| c.processing_preference),
            Some(ProcessingPreference::Edge),
            "Server-wins should propagate Desktop's newer Edge preference to Mobile"
        );

        // Device A explicitly switches back to Cloud consent and syncs -> authenticated Cloud SER succeeds!
        mobile_db
            .save_consent(ProcessingPreference::Cloud)
            .expect("switch back to cloud");
        client
            .sync_now(&mobile_db)
            .await
            .expect("sync cloud consent to server");

        let session = mobile_db.load_cloud_session().unwrap().expect("session");
        let ser_client = mv_core::CloudSerClient::new(&base_url)
            .expect("ser client")
            .with_bearer_token(Some(session.access_token));
        let audio = mv_core::AudioBuffer::new(
            mv_core::synthesize_demo_voice_pcm(16_000, 1000, 220.0),
            16_000,
            1000,
        )
        .expect("audio");
        let ser_res =
            mv_core::process_audio_with_preference(&mobile_db, &audio, Some(&ser_client), false)
                .await
                .expect("authenticated cloud SER");
        assert_eq!(ser_res.record.processing_type, ProcessingPreference::Cloud);

        server_handle.abort();
    }

    #[tokio::test]
    async fn crisis_notification_and_full_account_erasure_roundtrip() {
        let app = build_router(ApiState::new().expect("api state"));
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let server_handle = tokio::spawn(async move {
            axum::serve(listener, app).await.unwrap();
        });
        let base_url = format!("http://{addr}");

        let store = mv_core::EncryptedStore::open_in_memory("crisis-erase-key").expect("db");
        store.setup_pin_auth("112233").expect("pin");
        store
            .save_consent(ProcessingPreference::Edge)
            .expect("consent");
        mv_core::perform_edge_check_in(&store, None, 16_000, 1200).expect("check-in");

        let client = mv_core::CloudSyncClient::new(&base_url).expect("sync client");
        client
            .register(&store, "erase@moodvoice.app", "super-secret-pass", "Pixel 9")
            .await
            .expect("register");

        let push_ok = client
            .register_push_token(
                &store,
                &PushTokenRegistration {
                    platform: "android".to_string(),
                    device_id: "pixel-9-id".to_string(),
                    token: "fcm-demo-token-xyz".to_string(),
                    critical_alerts_granted: true,
                },
            )
            .await
            .expect("register push token");
        assert!(push_ok);

        let contact = mv_shared::TrustedContact {
            id: Uuid::new_v4(),
            name: "Sam".to_string(),
            phone: "+33699887766".to_string(),
            relationship: "Partner".to_string(),
            notification_tier: "crisis_only".to_string(),
        };
        let alert_res = client
            .notify_trusted_circle(
                &store,
                &TrustedCircleAlertRequest {
                    contacts: vec![contact],
                    severity: mv_shared::CrisisSeverity::High,
                    message: "Need support right now".to_string(),
                    user_confirmed: true,
                },
            )
            .await
            .expect("dispatch crisis alert");
        assert_eq!(alert_res.sent_count, 1);
        assert!(!alert_res.fallback_manual_sms);
        assert_eq!(store.get_crisis_audit_logs(90).unwrap().len(), 1);

        // Full local + cloud erasure (Story 5.3)
        let erase_res = client.delete_all_data(&store).await.expect("delete all");
        assert!(erase_res.local_wiped);
        assert!(erase_res.cloud_deleted);
        assert!(!store.bootstrap_state(false).unwrap().has_profile);

        // Deleted cloud account can no longer log in
        let login_err = client
            .login(&store, "erase@moodvoice.app", "super-secret-pass", "Pixel 9")
            .await;
        assert!(login_err.is_err());

        server_handle.abort();
    }

    #[tokio::test]
    async fn twilio_primary_and_messagebird_failover_sms_dispatch() {
        use crate::providers::{MessageBirdConfig, SmsConfig, SmsDispatcher, TwilioConfig};
        use std::sync::atomic::{AtomicBool, Ordering};
        use tokio::sync::Mutex;

        let twilio_should_fail = Arc::new(AtomicBool::new(false));
        let mb_should_fail = Arc::new(AtomicBool::new(false));
        let twilio_hits: Arc<Mutex<Vec<(String, String)>>> = Arc::new(Mutex::new(Vec::new()));
        let mb_hits: Arc<Mutex<Vec<(String, serde_json::Value)>>> =
            Arc::new(Mutex::new(Vec::new()));

        let t_fail = twilio_should_fail.clone();
        let t_hits = twilio_hits.clone();
        let twilio_mock = Router::new().route(
            "/2010-04-01/Accounts/AC_TEST_123/Messages.json",
            post(move |headers: HeaderMap, body: String| {
                let fail = t_fail.clone();
                let hits = t_hits.clone();
                async move {
                    let auth = headers
                        .get(header::AUTHORIZATION)
                        .and_then(|v| v.to_str().ok())
                        .unwrap_or("")
                        .to_string();
                    hits.lock().await.push((auth, body));
                    if fail.load(Ordering::SeqCst) {
                        StatusCode::SERVICE_UNAVAILABLE
                    } else {
                        StatusCode::CREATED
                    }
                }
            }),
        );

        let m_fail = mb_should_fail.clone();
        let m_hits = mb_hits.clone();
        let mb_mock = Router::new().route(
            "/messages",
            post(move |headers: HeaderMap, Json(payload): Json<serde_json::Value>| {
                let fail = m_fail.clone();
                let hits = m_hits.clone();
                async move {
                    let auth = headers
                        .get(header::AUTHORIZATION)
                        .and_then(|v| v.to_str().ok())
                        .unwrap_or("")
                        .to_string();
                    hits.lock().await.push((auth, payload));
                    if fail.load(Ordering::SeqCst) {
                        StatusCode::INTERNAL_SERVER_ERROR
                    } else {
                        StatusCode::CREATED
                    }
                }
            }),
        );

        let twilio_listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let twilio_base = format!("http://{}", twilio_listener.local_addr().unwrap());
        let twilio_handle = tokio::spawn(async move {
            axum::serve(twilio_listener, twilio_mock).await.unwrap();
        });

        let mb_listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let mb_base = format!("http://{}", mb_listener.local_addr().unwrap());
        let mb_handle = tokio::spawn(async move {
            axum::serve(mb_listener, mb_mock).await.unwrap();
        });

        let dispatcher = SmsDispatcher::new(SmsConfig {
            twilio: Some(TwilioConfig {
                account_sid: "AC_TEST_123".to_string(),
                auth_token: "secret_tok".to_string(),
                from_number: "+33100000000".to_string(),
                api_base: twilio_base,
            }),
            messagebird: Some(MessageBirdConfig {
                api_key: "mb_live_key".to_string(),
                originator: "MoodVoice".to_string(),
                api_base: mb_base,
            }),
        });

        let contacts = vec![mv_shared::TrustedContact {
            id: Uuid::new_v4(),
            name: "Maya".to_string(),
            phone: "+33 6 12 34 56 78".to_string(),
            relationship: "Sister".to_string(),
            notification_tier: "crisis_only".to_string(),
        }];

        // 1. Primary Twilio succeeds
        let ok_res = dispatcher
            .send_crisis_alerts(&contacts, "Need support now")
            .await;
        assert_eq!(ok_res.sent_count, 1);
        assert_eq!(ok_res.delivered_channels, vec!["twilio_sms"]);
        assert!(!ok_res.fallback_manual_sms);
        {
            let recorded = twilio_hits.lock().await;
            assert_eq!(recorded.len(), 1);
            assert!(recorded[0].0.starts_with("Basic "));
            assert!(recorded[0].1.contains("To=%2B33612345678"));
            assert!(recorded[0].1.contains("Need+support+now"));
        }

        // 2. Twilio 503 -> automatic MessageBird failover succeeds
        twilio_should_fail.store(true, Ordering::SeqCst);
        let failover_res = dispatcher
            .send_crisis_alerts(&contacts, "Failover alert")
            .await;
        assert_eq!(failover_res.sent_count, 1);
        assert_eq!(failover_res.delivered_channels, vec!["messagebird_sms"]);
        assert!(!failover_res.fallback_manual_sms);
        {
            let recorded = mb_hits.lock().await;
            assert_eq!(recorded.len(), 1);
            assert_eq!(recorded[0].0, "AccessKey mb_live_key");
            assert_eq!(recorded[0].1["originator"], "MoodVoice");
            assert_eq!(recorded[0].1["recipients"][0], "+33612345678");
            assert_eq!(recorded[0].1["body"], "Failover alert");
        }

        // 3. Both gateways failing -> signals manual 1-tap SMS fallback
        mb_should_fail.store(true, Ordering::SeqCst);
        let both_down = dispatcher
            .send_crisis_alerts(&contacts, "Emergency")
            .await;
        assert_eq!(both_down.sent_count, 0);
        assert_eq!(both_down.failed_count, 1);
        assert!(both_down.fallback_manual_sms);

        twilio_handle.abort();
        mb_handle.abort();
    }

    #[tokio::test]
    async fn apns_critical_alert_and_fcm_v1_high_priority_push_dispatch() {
        use crate::providers::{ApnsConfig, FcmConfig, PushConfig};
        use tokio::sync::Mutex;

        let apns_hits: Arc<Mutex<Vec<(String, String, serde_json::Value)>>> =
            Arc::new(Mutex::new(Vec::new()));
        let fcm_hits: Arc<Mutex<Vec<(String, serde_json::Value)>>> =
            Arc::new(Mutex::new(Vec::new()));

        let a_hits = apns_hits.clone();
        let apns_mock = Router::new().route(
            "/3/device/{token}",
            post(move |headers: HeaderMap, Json(payload): Json<serde_json::Value>| {
                let hits = a_hits.clone();
                async move {
                    let topic = headers
                        .get("apns-topic")
                        .and_then(|v| v.to_str().ok())
                        .unwrap_or("")
                        .to_string();
                    let prio = headers
                        .get("apns-priority")
                        .and_then(|v| v.to_str().ok())
                        .unwrap_or("")
                        .to_string();
                    hits.lock().await.push((topic, prio, payload));
                    StatusCode::OK
                }
            }),
        );

        let f_hits = fcm_hits.clone();
        let fcm_mock = Router::new().route(
            "/v1/projects/mv-prod/messages:send",
            post(move |headers: HeaderMap, Json(payload): Json<serde_json::Value>| {
                let hits = f_hits.clone();
                async move {
                    let auth = headers
                        .get(header::AUTHORIZATION)
                        .and_then(|v| v.to_str().ok())
                        .unwrap_or("")
                        .to_string();
                    hits.lock().await.push((auth, payload));
                    StatusCode::OK
                }
            }),
        );

        let apns_listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let apns_base = format!("http://{}", apns_listener.local_addr().unwrap());
        let apns_handle = tokio::spawn(async move {
            axum::serve(apns_listener, apns_mock).await.unwrap();
        });

        let fcm_listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let fcm_base = format!("http://{}", fcm_listener.local_addr().unwrap());
        let fcm_handle = tokio::spawn(async move {
            axum::serve(fcm_listener, fcm_mock).await.unwrap();
        });

        let state = ApiState::new()
            .expect("state")
            .with_push_config(PushConfig {
                fcm: Some(FcmConfig {
                    project_id: "mv-prod".to_string(),
                    access_token: "ya29.test-fcm".to_string(),
                    api_base: fcm_base,
                }),
                apns: Some(ApnsConfig {
                    bundle_id: "com.moodvoice.app".to_string(),
                    bearer_token: Some("apns-jwt-demo".to_string()),
                    key_pem: None,
                    key_id: None,
                    team_id: None,
                    api_base: apns_base,
                }),
            });

        let api_listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let api_base = format!("http://{}", api_listener.local_addr().unwrap());
        let api_handle = tokio::spawn(async move {
            axum::serve(api_listener, build_router(state)).await.unwrap();
        });

        let http = reqwest::Client::new();
        let auth: AuthTokensResponse = http
            .post(format!("{api_base}/v1/auth/register"))
            .json(&RegisterRequest {
                email: "push@moodvoice.app".to_string(),
                password: "password-12345".to_string(),
                device_name: "iPhone 16".to_string(),
            })
            .send()
            .await
            .unwrap()
            .json()
            .await
            .unwrap();

        // Register both an iOS (Critical Alerts enabled) and an Android device
        for reg in [
            PushTokenRegistration {
                platform: "ios".to_string(),
                device_id: "iphone-16".to_string(),
                token: "apns-device-token-1".to_string(),
                critical_alerts_granted: true,
            },
            PushTokenRegistration {
                platform: "android".to_string(),
                device_id: "pixel-9".to_string(),
                token: "fcm-device-token-2".to_string(),
                critical_alerts_granted: true,
            },
        ] {
            let r = http
                .post(format!("{api_base}/v1/devices/push-token"))
                .bearer_auth(&auth.access_token)
                .json(&reg)
                .send()
                .await
                .unwrap();
            assert_eq!(r.status(), StatusCode::NO_CONTENT);
        }

        // 1. Dispatch Crisis Check-In -> APNs Critical Alert (priority 10) + FCM HIGH priority
        let crisis_summary: PushDispatchSummary = http
            .post(format!("{api_base}/v1/notifications/dispatch"))
            .bearer_auth(&auth.access_token)
            .json(&PushDispatchRequest {
                category: NotificationCategory::CrisisCheckIn,
                title: "Gentle Check-In".to_string(),
                body: "Are you okay right now?".to_string(),
                deep_link: "moodvoice://crisis".to_string(),
            })
            .send()
            .await
            .unwrap()
            .json()
            .await
            .unwrap();
        assert_eq!(crisis_summary.attempted, 2);
        assert_eq!(crisis_summary.delivered, 2);
        assert_eq!(crisis_summary.failed, 0);
        assert!(crisis_summary.channels.contains(&"apns_critical".to_string()));
        assert!(crisis_summary.channels.contains(&"fcm_high_priority".to_string()));

        // 2. Dispatch Quiet Morning Reminder -> APNs passive (priority 5) + FCM NORMAL quiet channel
        let quiet_summary: PushDispatchSummary = http
            .post(format!("{api_base}/v1/notifications/dispatch"))
            .bearer_auth(&auth.access_token)
            .json(&PushDispatchRequest {
                category: NotificationCategory::MorningReminder,
                title: "Morning Readiness".to_string(),
                body: "Ready for your check-in?".to_string(),
                deep_link: "moodvoice://check-in".to_string(),
            })
            .send()
            .await
            .unwrap()
            .json()
            .await
            .unwrap();
        assert_eq!(quiet_summary.delivered, 2);
        assert!(quiet_summary.channels.contains(&"apns".to_string()));
        assert!(quiet_summary.channels.contains(&"fcm".to_string()));

        {
            let a = apns_hits.lock().await;
            assert_eq!(a.len(), 2);
            assert_eq!(a[0].0, "com.moodvoice.app");
            assert_eq!(a[0].1, "10");
            assert_eq!(a[0].2["aps"]["interruption-level"], "critical");
            assert_eq!(a[0].2["aps"]["sound"]["critical"], 1);
            assert_eq!(a[1].1, "5");
            assert_eq!(a[1].2["aps"]["interruption-level"], "passive");
        }
        {
            let f = fcm_hits.lock().await;
            assert_eq!(f.len(), 2);
            assert_eq!(f[0].0, "Bearer ya29.test-fcm");
            assert_eq!(f[0].1["message"]["android"]["priority"], "HIGH");
            assert_eq!(
                f[0].1["message"]["android"]["notification"]["channel_id"],
                "moodvoice_crisis_override"
            );
            assert_eq!(f[1].1["message"]["android"]["priority"], "NORMAL");
            assert_eq!(
                f[1].1["message"]["android"]["notification"]["channel_id"],
                "moodvoice_quiet_coach"
            );
        }

        api_handle.abort();
        apns_handle.abort();
        fcm_handle.abort();
    }
}
