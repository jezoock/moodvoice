use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use specta::Type;
use std::collections::BTreeMap;
use thiserror::Error;
use uuid::Uuid;

/// Supported primary and secondary emotional labels (parity with Story 2.2 / 2.4).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum Emotion {
    Calm,
    Content,
    Focused,
    Energized,
    Mixed,
    Tired,
    Anxious,
    Stressed,
    Sad,
    Overwhelmed,
}

impl Emotion {
    pub const ALL: [Emotion; 10] = [
        Emotion::Calm,
        Emotion::Content,
        Emotion::Focused,
        Emotion::Energized,
        Emotion::Mixed,
        Emotion::Tired,
        Emotion::Anxious,
        Emotion::Stressed,
        Emotion::Sad,
        Emotion::Overwhelmed,
    ];

    pub fn as_str(self) -> &'static str {
        match self {
            Emotion::Calm => "calm",
            Emotion::Content => "content",
            Emotion::Focused => "focused",
            Emotion::Energized => "energized",
            Emotion::Mixed => "mixed",
            Emotion::Tired => "tired",
            Emotion::Anxious => "anxious",
            Emotion::Stressed => "stressed",
            Emotion::Sad => "sad",
            Emotion::Overwhelmed => "overwhelmed",
        }
    }

    pub fn from_label(label: &str) -> Option<Self> {
        match label {
            "calm" => Some(Emotion::Calm),
            "content" => Some(Emotion::Content),
            "focused" => Some(Emotion::Focused),
            "energized" => Some(Emotion::Energized),
            "mixed" => Some(Emotion::Mixed),
            "tired" => Some(Emotion::Tired),
            "anxious" => Some(Emotion::Anxious),
            "stressed" => Some(Emotion::Stressed),
            "sad" => Some(Emotion::Sad),
            "overwhelmed" => Some(Emotion::Overwhelmed),
            _ => None,
        }
    }

    /// Maps detected emotion to baseline Emotional Readiness Score (1-10).
    pub fn readiness_score(self) -> u8 {
        match self {
            Emotion::Energized => 9,
            Emotion::Content => 8,
            Emotion::Calm | Emotion::Focused => 7,
            Emotion::Mixed => 5,
            Emotion::Tired | Emotion::Anxious => 4,
            Emotion::Stressed => 3,
            Emotion::Sad => 2,
            Emotion::Overwhelmed => 1,
        }
    }
}

/// Adaptive communication & visual tone level (FR15, FR16).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum ToneLevel {
    Standard,
    Neutral,
    Clinical,
}

impl ToneLevel {
    pub fn from_readiness_score(score: u8) -> Self {
        match score {
            6..=10 => ToneLevel::Standard,
            3..=5 => ToneLevel::Neutral,
            _ => ToneLevel::Clinical,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            ToneLevel::Standard => "standard",
            ToneLevel::Neutral => "neutral",
            ToneLevel::Clinical => "clinical",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum EmotionalIntensity {
    Mild,
    Moderate,
    Strong,
}

impl EmotionalIntensity {
    pub fn from_confidence(confidence: f64) -> Self {
        if confidence > 0.75 {
            Self::Strong
        } else if confidence >= 0.5 {
            Self::Moderate
        } else {
            Self::Mild
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Mild => "mild",
            Self::Moderate => "moderate",
            Self::Strong => "strong",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum ProcessingPreference {
    Edge,
    Cloud,
}

impl ProcessingPreference {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Edge => "edge",
            Self::Cloud => "cloud",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum AuthMethod {
    Biometric,
    Pin,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CheckInRecord {
    pub id: i64,
    #[serde(default = "Uuid::new_v4")]
    pub client_uuid: Uuid,
    pub readiness_score: u8,
    pub emotion_detected: Emotion,
    pub processing_type: ProcessingPreference,
    pub duration_ms: u32,
    pub timestamp: DateTime<Utc>,
    pub coach_response: String,
    pub secondary_emotions: Vec<Emotion>,
    pub intensity: EmotionalIntensity,
    pub confidence: f64,
    pub confirmed_emotion: Option<Emotion>,
    pub is_confirmed: bool,
    pub was_corrected: bool,
    pub user_notes: Option<String>,
    pub tone_level: ToneLevel,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct BaselineComparison {
    pub current_score: u8,
    pub baseline_average: Option<f64>,
    pub delta: Option<f64>,
    pub sample_count: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct ConsentRecord {
    pub id: i64,
    pub processing_preference: ProcessingPreference,
    pub granted_at: DateTime<Utc>,
    pub version: u32,
    pub sync_status: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct TrustedContact {
    pub id: Uuid,
    pub name: String,
    pub phone: String,
    pub relationship: String,
    pub notification_tier: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct AppBootstrapState {
    pub has_profile: bool,
    pub auth_method: Option<AuthMethod>,
    pub is_authenticated: bool,
    pub has_completed_onboarding: bool,
    pub has_biometric_consent: bool,
    pub processing_preference: Option<ProcessingPreference>,
    pub has_research_consent_choice: bool,
    pub has_trusted_circle_setup: bool,
    pub has_acknowledged_disclaimers: bool,
    pub has_completed_first_check_in: bool,
    pub active_tone: ToneLevel,
    pub latest_check_in: Option<CheckInRecord>,
    pub baseline: Option<BaselineComparison>,
}

/// Request payload for cloud voice emotion analysis (audio processed in RAM only, NFR10).
#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CloudAnalyzeRequest {
    pub audio_base64: String,
    pub duration_ms: u32,
    pub sample_rate: u32,
}

/// Response payload from cloud SER endpoint (parity with CloudEmotionResult).
#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CloudEmotionResult {
    pub primary_emotion: Emotion,
    pub confidence: f64,
    pub all_emotions: BTreeMap<String, f64>,
    pub processing_time_ms: u32,
    pub secondary_emotions: Vec<Emotion>,
    pub intensity: EmotionalIntensity,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CrisisHotline {
    pub country: String,
    pub name: String,
    pub number: String,
    pub description: String,
    pub is_text_line: bool,
    pub action_uri: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct PinVerifyResult {
    pub authenticated: bool,
    pub remaining_attempts: u32,
    pub locked_until: Option<DateTime<Utc>>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct RecordingStatus {
    pub is_recording: bool,
    pub duration_ms: u32,
    pub amplitude: f64,
    pub silence_detected: bool,
    pub source: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CheckInSubmissionResult {
    pub record: CheckInRecord,
    pub baseline: BaselineComparison,
    pub used_edge_fallback: bool,
}

// --- Phase 3: Cloud Auth (NFR12 <= 1h JWT) & Cross-Device Sync (Epic 7) ---

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct RegisterRequest {
    pub email: String,
    pub password: String,
    pub device_name: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct LoginRequest {
    pub email: String,
    pub password: String,
    pub device_name: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct RefreshTokenRequest {
    pub refresh_token: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct AuthTokensResponse {
    pub user_id: Uuid,
    pub email: String,
    pub access_token: String,
    pub refresh_token: String,
    pub access_expires_at: DateTime<Utc>,
    pub refresh_expires_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct SyncConsentEvent {
    pub processing_preference: ProcessingPreference,
    pub granted_at: DateTime<Utc>,
    pub version: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct SyncPreferenceUpdate {
    pub processing_preference: Option<ProcessingPreference>,
    pub research_opted_in: Option<bool>,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct SyncPushRequest {
    pub device_id: String,
    pub check_ins: Vec<CheckInRecord>,
    pub consents: Vec<SyncConsentEvent>,
    pub preference_update: Option<SyncPreferenceUpdate>,
    pub since: Option<DateTime<Utc>>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct SyncResponse {
    pub synced_at: DateTime<Utc>,
    pub accepted_check_ins: u32,
    pub check_ins: Vec<CheckInRecord>,
    pub latest_consent: Option<SyncConsentEvent>,
    pub server_preferences: Option<SyncPreferenceUpdate>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct SyncStatus {
    pub is_online: bool,
    pub is_signed_in: bool,
    pub cloud_email: Option<String>,
    pub cloud_api_url: String,
    pub pending_count: u32,
    pub last_synced_at: Option<DateTime<Utc>>,
    pub last_error: Option<String>,
}

/// Offline-cached emotional readiness & pattern summary (Stories 7.1–7.3).
#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CachedPatternSummary {
    pub period_days: u32,
    pub check_in_count: u32,
    pub average_readiness: Option<f64>,
    pub dominant_emotion: Option<Emotion>,
    pub trend_direction: String,
    pub note: String,
    pub generated_at: DateTime<Utc>,
}

// --- Phase 4: Epic 3 (Pattern Intelligence & Personalized Guidance) ---

/// User-selected tone preference (Story 3.9). Note: crisis safety escalation overrides non-clinical settings.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum TonePreference {
    Auto,
    Standard,
    Neutral,
    Clinical,
}

impl TonePreference {
    pub fn as_str(self) -> &'static str {
        match self {
            TonePreference::Auto => "auto",
            TonePreference::Standard => "standard",
            TonePreference::Neutral => "neutral",
            TonePreference::Clinical => "clinical",
        }
    }

    pub fn from_str_opt(s: &str) -> Option<Self> {
        match s {
            "auto" => Some(TonePreference::Auto),
            "standard" => Some(TonePreference::Standard),
            "neutral" => Some(TonePreference::Neutral),
            "clinical" => Some(TonePreference::Clinical),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct PatternInsight {
    pub kind: String,
    pub title: String,
    pub narrative: String,
    pub confidence: f64,
    pub timeframe_days: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct TriggerCorrelation {
    pub trigger_label: String,
    pub occurrences: u32,
    pub avg_readiness: f64,
    pub impact_delta: f64,
    pub description: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct RecoveryPrediction {
    pub is_dipping: bool,
    pub expected_recovery_days: Option<u32>,
    pub confidence: f64,
    pub guidance: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct GuidanceRecommendation {
    pub id: String,
    pub category: String,
    pub title: String,
    pub description: String,
    pub action_label: String,
    pub action_route: Option<String>,
    pub external_uri: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct MusicPlaylist {
    pub id: String,
    pub title: String,
    pub mood_target: String,
    pub provider: String,
    pub description: String,
    pub uri: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct PatternIntelligenceReport {
    pub period_days: u32,
    pub check_in_count: u32,
    pub average_readiness: Option<f64>,
    pub dominant_emotion: Option<Emotion>,
    pub trend_direction: String,
    pub patterns: Vec<PatternInsight>,
    pub triggers: Vec<TriggerCorrelation>,
    pub recovery: RecoveryPrediction,
    pub monthly_narrative: String,
    pub recommendations: Vec<GuidanceRecommendation>,
    pub playlists: Vec<MusicPlaylist>,
    pub generated_at: DateTime<Utc>,
}

// --- Phase 4: Epic 4 (Safety Net & Trusted Circle) ---

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum CrisisSeverity {
    None,
    Elevated,
    High,
    Critical,
}

impl CrisisSeverity {
    pub fn as_str(self) -> &'static str {
        match self {
            CrisisSeverity::None => "none",
            CrisisSeverity::Elevated => "elevated",
            CrisisSeverity::High => "high",
            CrisisSeverity::Critical => "critical",
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CrisisAssessment {
    pub severity: CrisisSeverity,
    pub recommended_tone: ToneLevel,
    pub triggers_im_okay_prompt: bool,
    pub reasons: Vec<String>,
    pub notify_eligible_contacts: u32,
    pub post_crisis_follow_up_due: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct CrisisAuditEntry {
    pub id: i64,
    pub event_type: String,
    pub severity: CrisisSeverity,
    pub details: String,
    pub timestamp: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct TrustedCircleAlertRequest {
    pub contacts: Vec<TrustedContact>,
    pub severity: CrisisSeverity,
    pub message: String,
    pub user_confirmed: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct TrustedCircleAlertResult {
    pub sent_count: u32,
    pub delivered_channels: Vec<String>,
    pub fallback_manual_sms: bool,
    pub audit_entry: CrisisAuditEntry,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct ProfessionalResource {
    pub name: String,
    pub category: String,
    pub description: String,
    pub region: String,
    pub uri: String,
}

// --- Phase 4: Epic 5 (Data Ownership & Privacy Control) ---

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct DataOwnershipSummary {
    pub total_check_ins: u32,
    pub total_consents: u32,
    pub trusted_contacts_count: u32,
    pub crisis_audit_count: u32,
    pub processing_preference: Option<ProcessingPreference>,
    pub research_opted_in: bool,
    pub tone_preference: TonePreference,
    pub sqlcipher_encrypted: bool,
    pub trusted_circle_separate_key: bool,
    pub cloud_synced_email: Option<String>,
    pub oldest_check_in: Option<DateTime<Utc>>,
    pub newest_check_in: Option<DateTime<Utc>>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct DataExportBundle {
    pub format: String,
    pub filename: String,
    pub content: String,
    pub exported_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct DeleteAccountResult {
    pub local_wiped: bool,
    pub cloud_deleted: bool,
    pub message: String,
}

// --- Phase 5: Epic 6 (Engagement Customization, Notifications & Widgets) ---

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Type)]
#[serde(rename_all = "snake_case")]
pub enum NotificationCategory {
    MorningReminder,
    PatternInsight,
    WeeklySummary,
    CrisisCheckIn,
}

impl NotificationCategory {
    pub fn as_str(self) -> &'static str {
        match self {
            NotificationCategory::MorningReminder => "morning_reminder",
            NotificationCategory::PatternInsight => "pattern_insight",
            NotificationCategory::WeeklySummary => "weekly_summary",
            NotificationCategory::CrisisCheckIn => "crisis_check_in",
        }
    }

    pub fn is_crisis(self) -> bool {
        matches!(self, NotificationCategory::CrisisCheckIn)
    }
}

/// Quiet Coach notification preferences (Stories 6.1–6.6).
/// Minimal defaults: non-crisis reminders OFF by default; crisis safety ON by default.
#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct NotificationSettings {
    pub morning_reminder_enabled: bool,
    pub morning_reminder_time: String,
    pub pattern_insights_enabled: bool,
    pub weekly_summary_enabled: bool,
    pub weekly_summary_day: String,
    pub crisis_check_ins_enabled: bool,
    pub quiet_hours_enabled: bool,
    pub quiet_hours_start: String,
    pub quiet_hours_end: String,
    pub respect_system_dnd: bool,
    pub crisis_dnd_override: bool,
    pub updated_at: DateTime<Utc>,
}

impl Default for NotificationSettings {
    fn default() -> Self {
        Self {
            morning_reminder_enabled: false,
            morning_reminder_time: "07:00".to_string(),
            pattern_insights_enabled: false,
            weekly_summary_enabled: false,
            weekly_summary_day: "sunday".to_string(),
            crisis_check_ins_enabled: true,
            quiet_hours_enabled: true,
            quiet_hours_start: "22:00".to_string(),
            quiet_hours_end: "07:00".to_string(),
            respect_system_dnd: true,
            crisis_dnd_override: true,
            updated_at: Utc::now(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct NotificationEvaluation {
    pub category: NotificationCategory,
    pub allowed: bool,
    pub bypasses_dnd: bool,
    pub title: String,
    pub body: String,
    pub deep_link: String,
    pub reason: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct PushTokenRegistration {
    pub platform: String,
    pub device_id: String,
    pub token: String,
    pub critical_alerts_granted: bool,
}

/// Privacy-safe Home Screen Widget payload for iOS WidgetKit & Android Jetpack Glance
/// (Stories 6.7 & 6.8). Strictly omits emotion labels, coach text, and personal notes!
#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct WidgetSnapshot {
    pub has_check_in_today: bool,
    pub readiness_score: Option<u8>,
    pub baseline_status: String,
    pub baseline_average: Option<f64>,
    pub last_check_in_iso: Option<String>,
    pub deep_link_dashboard: String,
    pub deep_link_check_in: String,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Type)]
#[serde(rename_all = "camelCase")]
pub struct PocStatusReport {
    pub sqlcipher_verified: bool,
    pub mfcc_frames: u32,
    pub mfcc_coefficients: u32,
    pub ml_inference_ms: u32,
    pub ml_engine: String,
    pub detected_emotion: Emotion,
    pub readiness_score: u8,
    pub tone_level: ToneLevel,
    pub coach_response: String,
}

#[derive(Debug, Error, Serialize, Deserialize, Type)]
#[serde(tag = "code", content = "message", rename_all = "snake_case")]
pub enum AppError {
    #[error("Voice consent must be granted before check-in")]
    ConsentRequired(String),
    #[error("Invalid input: {0}")]
    Validation(String),
    #[error("Authentication failed: {0}")]
    Auth(String),
    #[error("Storage error: {0}")]
    Storage(String),
    #[error("Audio processing error: {0}")]
    Audio(String),
    #[error("ML inference error: {0}")]
    Inference(String),
    #[error("Network or sync error: {0}")]
    Network(String),
    #[error("Rate limit exceeded: {0}")]
    RateLimited(String),
}
