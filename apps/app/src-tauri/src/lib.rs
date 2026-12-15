mod audio;

use std::path::PathBuf;
use std::sync::Mutex;

use audio::NativeAudioRecorder;
use mv_core::{
    AudioBuffer, CloudSerClient, CloudSyncClient, EncryptedStore, KeyProvider, OsKeyProvider,
    VaultKeys, process_audio_with_preference_localized,
};
use mv_shared::{
    AppBootstrapState, AppError, CachedPatternSummary, CheckInRecord, CheckInSubmissionResult,
    ConsentRecord, CrisisAssessment, CrisisAuditEntry, CrisisHotline, CrisisSeverity,
    DataExportBundle, DataOwnershipSummary, DeleteAccountResult, Emotion, NotificationCategory,
    NotificationEvaluation, NotificationSettings, PatternIntelligenceReport, PinVerifyResult,
    PocStatusReport, ProcessingPreference, ProfessionalResource, PushTokenRegistration,
    RecordingStatus, SyncStatus, TonePreference, TrustedCircleAlertRequest,
    TrustedCircleAlertResult, TrustedContact, WidgetSnapshot,
};
#[cfg(desktop)]
use tauri::Emitter;
use tauri::{AppHandle, Manager, State};

const DEFAULT_API_URL: &str = "http://localhost:8085";

struct AppSessionState {
    is_authenticated: Mutex<bool>,
    vault_keys: Mutex<Option<VaultKeys>>,
    recorder: NativeAudioRecorder,
    /// Short-lived (< 55s) in-RAM audio buffer kept ONLY if a Cloud request fails, enabling
    /// zero-loss Retry Cloud or Fallback to Edge without re-recording (fixes legacy Flutter bug).
    pending_audio: Mutex<Option<AudioBuffer>>,
}

impl Default for AppSessionState {
    fn default() -> Self {
        Self {
            is_authenticated: Mutex::new(false),
            vault_keys: Mutex::new(None),
            recorder: NativeAudioRecorder::default(),
            pending_audio: Mutex::new(None),
        }
    }
}

fn resolve_db_dir(app: &AppHandle) -> Result<PathBuf, AppError> {
    app.path()
        .app_data_dir()
        .map_err(|e| AppError::Storage(format!("Failed to resolve app_data_dir: {e}")))
}

fn resolve_vault_keys(app: &AppHandle, state: &AppSessionState) -> Result<VaultKeys, AppError> {
    let mut guard = state
        .vault_keys
        .lock()
        .map_err(|_| AppError::Storage("Vault key lock poisoned".to_string()))?;
    if let Some(ref cached) = *guard {
        return Ok(cached.clone());
    }
    let provider = OsKeyProvider::new(resolve_db_dir(app)?);
    let keys = provider.load_or_create_keys()?;
    *guard = Some(keys.clone());
    Ok(keys)
}

fn open_store(
    app: &AppHandle,
    state: &AppSessionState,
) -> Result<(EncryptedStore, VaultKeys), AppError> {
    let db_path = resolve_db_dir(app)?.join("moodvoice.db");
    let keys = resolve_vault_keys(app, state)?;
    let store = EncryptedStore::open(&db_path, &keys.db_key)?;
    Ok((store, keys))
}

fn resolve_api_url(store: &EncryptedStore, override_url: Option<&str>) -> String {
    if let Some(u) = override_url.map(str::trim).filter(|s| !s.is_empty()) {
        return u.to_string();
    }
    if let Ok(Some(session)) = store.load_cloud_session()
        && !session.api_url.trim().is_empty()
    {
        return session.api_url;
    }
    std::env::var("MOODVOICE_API_URL").unwrap_or_else(|_| DEFAULT_API_URL.to_string())
}

fn resolve_cloud_client(store: &EncryptedStore) -> Option<CloudSerClient> {
    let url = resolve_api_url(store, None);
    let token = store
        .load_cloud_session()
        .ok()
        .flatten()
        .map(|s| s.access_token);
    CloudSerClient::new(url)
        .ok()
        .map(|c| c.with_bearer_token(token))
}

fn resolve_sync_client(
    store: &EncryptedStore,
    override_url: Option<&str>,
) -> Result<CloudSyncClient, AppError> {
    CloudSyncClient::new(resolve_api_url(store, override_url))
}

fn is_session_authenticated(state: &AppSessionState) -> Result<bool, AppError> {
    state
        .is_authenticated
        .lock()
        .map(|g| *g)
        .map_err(|_| AppError::Auth("Session lock poisoned".to_string()))
}

fn set_session_authenticated(state: &AppSessionState, value: bool) -> Result<(), AppError> {
    let mut guard = state
        .is_authenticated
        .lock()
        .map_err(|_| AppError::Auth("Session lock poisoned".to_string()))?;
    *guard = value;
    Ok(())
}

fn store_pending_audio(state: &AppSessionState, buffer: AudioBuffer) {
    if let Ok(mut slot) = state.pending_audio.lock() {
        *slot = Some(buffer);
    }
}

fn take_pending_audio(state: &AppSessionState) -> Result<AudioBuffer, AppError> {
    let mut slot = state
        .pending_audio
        .lock()
        .map_err(|_| AppError::Audio("Pending audio lock poisoned".to_string()))?;
    let buffer = slot.take().ok_or_else(|| {
        AppError::Audio("No pending voice recording available. Please record again.".to_string())
    })?;
    if buffer.is_expired() {
        drop(buffer);
        return Err(AppError::Audio(
            "Voice buffer expired after 55s privacy window (NFR10). Please record again."
                .to_string(),
        ));
    }
    Ok(buffer)
}

#[tauri::command]
fn bootstrap_app_state(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn setup_pin_auth(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    pin: String,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.setup_pin_auth(&pin)?;
    set_session_authenticated(&state, true)?;
    store.bootstrap_state(true)
}

#[tauri::command]
fn setup_biometric_auth(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.setup_biometric_auth()?;
    set_session_authenticated(&state, true)?;
    store.bootstrap_state(true)
}

#[tauri::command]
fn verify_pin_auth(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    pin: String,
) -> Result<PinVerifyResult, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let result = store.verify_pin_auth(&pin)?;
    if result.authenticated {
        set_session_authenticated(&state, true)?;
    }
    Ok(result)
}

#[tauri::command]
fn complete_biometric_unlock(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<bool, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let boot = store.bootstrap_state(false)?;
    if !boot.has_profile {
        return Ok(false);
    }
    set_session_authenticated(&state, true)?;
    Ok(true)
}

#[tauri::command]
fn lock_session(state: State<'_, AppSessionState>) -> Result<(), AppError> {
    let _ = state.recorder.cancel();
    if let Ok(mut slot) = state.pending_audio.lock() {
        *slot = None;
    }
    set_session_authenticated(&state, false)
}

#[tauri::command]
fn complete_onboarding(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.complete_onboarding()?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn save_biometric_consent(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    preference: ProcessingPreference,
) -> Result<ConsentRecord, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.save_consent(preference)
}

#[tauri::command]
fn get_latest_consent(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<Option<ConsentRecord>, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.latest_consent()
}

#[tauri::command]
fn save_research_consent(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    opted_in: bool,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.save_research_consent(opted_in)?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn get_trusted_contacts(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<Vec<TrustedContact>, AppError> {
    let (store, keys) = open_store(&app, &state)?;
    store.get_trusted_contacts(&keys.trusted_circle_key)
}

#[tauri::command]
fn save_trusted_contacts(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    contacts: Vec<TrustedContact>,
) -> Result<AppBootstrapState, AppError> {
    let (store, keys) = open_store(&app, &state)?;
    store.save_trusted_contacts(&contacts, &keys.trusted_circle_key)?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn skip_trusted_circle(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.skip_trusted_circle()?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn acknowledge_disclaimers(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.acknowledge_disclaimers()?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn get_crisis_hotlines(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    country_code: Option<String>,
) -> Vec<CrisisHotline> {
    if let Ok((store, _)) = open_store(&app, &state)
        && let Ok(cached) = store.get_cached_hotlines(country_code.as_deref())
    {
        return cached;
    }
    mv_core::crisis_hotlines(country_code.as_deref())
}

#[tauri::command]
fn start_native_recording(state: State<'_, AppSessionState>) -> Result<RecordingStatus, AppError> {
    if let Ok(mut slot) = state.pending_audio.lock() {
        *slot = None;
    }
    state.recorder.start()
}

#[tauri::command]
fn poll_recording_status(state: State<'_, AppSessionState>) -> Result<RecordingStatus, AppError> {
    state.recorder.status()
}

#[tauri::command]
fn cancel_native_recording(state: State<'_, AppSessionState>) -> Result<(), AppError> {
    if let Ok(mut slot) = state.pending_audio.lock() {
        *slot = None;
    }
    state.recorder.cancel()
}

#[tauri::command]
fn discard_pending_audio(state: State<'_, AppSessionState>) -> Result<(), AppError> {
    if let Ok(mut slot) = state.pending_audio.lock() {
        *slot = None;
    }
    Ok(())
}

/// Stops native `cpal` capture and processes the captured PCM buffer according to user consent.
/// If Cloud SER fails (network/timeout), retains the zeroizable RAM buffer for Retry or Edge Fallback.
#[tauri::command]
async fn stop_and_analyze_native_recording(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    locale: Option<String>,
) -> Result<CheckInSubmissionResult, AppError> {
    let audio = state.recorder.stop()?;
    let (store, _) = open_store(&app, &state)?;
    let cloud = resolve_cloud_client(&store);
    let loc = locale.as_deref().unwrap_or("en");

    match process_audio_with_preference_localized(&store, &audio, cloud.as_ref(), false, loc).await {
        Ok(result) => {
            drop(audio); // Immediately zeroize RAM buffer on success (NFR10)
            let _ = publish_widget_snapshot(&app, &store);
            Ok(result)
        }
        Err(err) => {
            // Preserve buffer in short-lived RAM slot so Retry Cloud or Edge Fallback succeeds!
            store_pending_audio(&state, audio);
            Err(err)
        }
    }
}

/// Processes PCM samples captured by WebView (`MediaStream` / AudioContext on mobile or fallback).
#[tauri::command]
async fn analyze_pcm_check_in(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    samples: Vec<f64>,
    sample_rate: u32,
    duration_ms: u32,
    locale: Option<String>,
) -> Result<CheckInSubmissionResult, AppError> {
    let audio = AudioBuffer::new(samples, sample_rate as usize, duration_ms)?;
    let (store, _) = open_store(&app, &state)?;
    let cloud = resolve_cloud_client(&store);
    let loc = locale.as_deref().unwrap_or("en");

    match process_audio_with_preference_localized(&store, &audio, cloud.as_ref(), false, loc).await {
        Ok(result) => {
            drop(audio);
            let _ = publish_widget_snapshot(&app, &store);
            Ok(result)
        }
        Err(err) => {
            store_pending_audio(&state, audio);
            Err(err)
        }
    }
}

/// Retries the buffered RAM recording against Cloud SER, or immediately falls back to Edge ML.
#[tauri::command]
async fn retry_pending_check_in(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    use_edge_fallback: bool,
    locale: Option<String>,
) -> Result<CheckInSubmissionResult, AppError> {
    let audio = take_pending_audio(&state)?;
    let (store, _) = open_store(&app, &state)?;
    let cloud = resolve_cloud_client(&store);
    let loc = locale.as_deref().unwrap_or("en");

    match process_audio_with_preference_localized(
        &store,
        &audio,
        cloud.as_ref(),
        use_edge_fallback,
        loc,
    )
    .await
    {
        Ok(result) => {
            drop(audio); // Immediately zeroize RAM buffer
            let _ = publish_widget_snapshot(&app, &store);
            Ok(result)
        }
        Err(err) => {
            if !use_edge_fallback {
                store_pending_audio(&state, audio);
            }
            Err(err)
        }
    }
}

/// Guided check-in command (fallback demo audio when no hardware mic is present).
#[tauri::command]
async fn perform_check_in(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    duration_ms: u32,
    locale: Option<String>,
) -> Result<CheckInSubmissionResult, AppError> {
    let demo_samples = mv_core::synthesize_demo_voice_pcm(16_000, duration_ms.max(1000), 185.0);
    let audio = AudioBuffer::new(demo_samples, 16_000, duration_ms.max(1000))?;
    let (store, _) = open_store(&app, &state)?;
    let cloud = resolve_cloud_client(&store);
    let loc = locale.as_deref().unwrap_or("en");

    match process_audio_with_preference_localized(&store, &audio, cloud.as_ref(), false, loc).await {
        Ok(result) => {
            drop(audio);
            let _ = publish_widget_snapshot(&app, &store);
            Ok(result)
        }
        Err(err) => {
            store_pending_audio(&state, audio);
            Err(err)
        }
    }
}

#[tauri::command]
fn confirm_check_in(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    check_in_id: i64,
    confirmed_emotion: Emotion,
    notes: Option<String>,
) -> Result<(), AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.confirm_check_in(check_in_id, confirmed_emotion, notes)
}

#[tauri::command]
fn get_recent_check_ins(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    limit: Option<usize>,
) -> Result<Vec<CheckInRecord>, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.recent_check_ins(limit.unwrap_or(10))
}

#[tauri::command]
fn get_check_in_history(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    days: Option<u32>,
) -> Result<Vec<CheckInRecord>, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.check_ins_within_days(days.unwrap_or(7))
}

#[tauri::command]
fn get_cached_pattern_summary(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    days: Option<u32>,
    is_online: Option<bool>,
) -> Result<CachedPatternSummary, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.cached_pattern_summary(days.unwrap_or(7), is_online.unwrap_or(true))
}

#[tauri::command]
async fn get_sync_status(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<SyncStatus, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let client = resolve_sync_client(&store, None)?;
    let is_online = client.check_health().await;
    client.status(&store, is_online)
}

#[tauri::command]
async fn cloud_register(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    email: String,
    password: String,
    device_name: String,
    api_url: Option<String>,
) -> Result<SyncStatus, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let client = resolve_sync_client(&store, api_url.as_deref())?;
    client.register(&store, &email, &password, &device_name).await
}

#[tauri::command]
async fn cloud_login(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    email: String,
    password: String,
    device_name: String,
    api_url: Option<String>,
) -> Result<SyncStatus, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let client = resolve_sync_client(&store, api_url.as_deref())?;
    client.login(&store, &email, &password, &device_name).await
}

#[tauri::command]
async fn cloud_logout(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<SyncStatus, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let client = resolve_sync_client(&store, None)?;
    client.logout(&store).await
}

#[tauri::command]
async fn trigger_sync_now(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<SyncStatus, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let client = resolve_sync_client(&store, None)?;
    client.sync_now(&store).await
}

// --- Phase 4 Commands: Epics 3 (Patterns), 4 (Safety Net), 5 (Data Ownership) ---

#[tauri::command]
fn get_pattern_intelligence(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    days: Option<u32>,
    locale: Option<String>,
) -> Result<PatternIntelligenceReport, AppError> {
    let period = days.unwrap_or(30);
    let (store, _) = open_store(&app, &state)?;
    let records = store.check_ins_within_days(period)?;
    Ok(mv_core::analyze_pattern_intelligence_localized(
        &records,
        period,
        locale.as_deref().unwrap_or("en"),
    ))
}

#[tauri::command]
fn set_tone_preference(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    preference: TonePreference,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.set_tone_preference(preference)?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
fn get_crisis_assessment(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    locale: Option<String>,
) -> Result<CrisisAssessment, AppError> {
    let (store, keys) = open_store(&app, &state)?;
    let recent = store.recent_check_ins(7)?;
    let contacts = store.get_trusted_contacts(&keys.trusted_circle_key).unwrap_or_default();
    let tone_pref = store.get_tone_preference()?;
    let followup_due = store.has_pending_post_crisis_followup()?;
    Ok(mv_core::assess_crisis_state_localized(
        &recent,
        &contacts,
        tone_pref,
        followup_due,
        locale.as_deref().unwrap_or("en"),
    ))
}

#[tauri::command]
fn respond_im_okay(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    is_okay: bool,
    note: Option<String>,
) -> Result<CrisisAuditEntry, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let event = if is_okay {
        "im_okay_confirmed"
    } else {
        "im_okay_needs_support"
    };
    let severity = if is_okay {
        CrisisSeverity::Elevated
    } else {
        CrisisSeverity::High
    };
    let details = note
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| {
            if is_okay {
                "User confirmed they are safe right now.".to_string()
            } else {
                "User requested support from I'm Okay prompt.".to_string()
            }
        });
    store.record_crisis_audit(event, severity, &details)
}

#[tauri::command]
fn complete_post_crisis_followup(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    note: Option<String>,
) -> Result<CrisisAuditEntry, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let text = note
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "User completed gentle post-crisis follow-up check.".to_string());
    store.complete_post_crisis_followup(&text)
}

#[tauri::command]
async fn notify_trusted_circle(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    message: String,
    severity: CrisisSeverity,
    user_confirmed: bool,
) -> Result<TrustedCircleAlertResult, AppError> {
    let (store, keys) = open_store(&app, &state)?;
    let contacts = store.get_trusted_contacts(&keys.trusted_circle_key)?;
    let client = resolve_sync_client(&store, None)?;
    client
        .notify_trusted_circle(
            &store,
            &TrustedCircleAlertRequest {
                contacts,
                severity,
                message,
                user_confirmed,
            },
        )
        .await
}

#[tauri::command]
fn get_professional_resources(
    region: Option<String>,
    locale: Option<String>,
) -> Vec<ProfessionalResource> {
    mv_core::professional_resources_localized(region.as_deref(), locale.as_deref().unwrap_or("en"))
}

#[tauri::command]
fn get_crisis_audit_logs(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    days: Option<u32>,
) -> Result<Vec<CrisisAuditEntry>, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.get_crisis_audit_logs(days.unwrap_or(90))
}

#[tauri::command]
fn get_data_ownership_summary(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<DataOwnershipSummary, AppError> {
    let (store, keys) = open_store(&app, &state)?;
    store.data_ownership_summary(&keys.trusted_circle_key)
}

#[tauri::command]
fn export_user_data(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    format: String,
) -> Result<DataExportBundle, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.export_user_data(&format)
}

#[tauri::command]
fn update_processing_preference(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    preference: ProcessingPreference,
) -> Result<AppBootstrapState, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.save_consent(preference)?;
    store.bootstrap_state(is_session_authenticated(&state)?)
}

#[tauri::command]
async fn delete_all_data(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<DeleteAccountResult, AppError> {
    let _ = state.recorder.cancel();
    if let Ok(mut slot) = state.pending_audio.lock() {
        *slot = None;
    }
    let (store, _) = open_store(&app, &state)?;
    let client = resolve_sync_client(&store, None)?;
    let result = client.delete_all_data(&store).await?;
    let _ = publish_widget_snapshot(&app, &store);
    set_session_authenticated(&state, false)?;
    Ok(result)
}

// --- Phase 5 Commands: Epic 6 (Notifications, Quiet Hours/DND & Home Screen Widgets) ---

fn publish_widget_snapshot(
    app: &AppHandle,
    store: &EncryptedStore,
) -> Result<WidgetSnapshot, AppError> {
    let recent = store.recent_check_ins(7)?;
    let snapshot = mv_core::build_widget_snapshot(&recent);
    let widget_path = resolve_db_dir(app)?.join("widget_snapshot.json");
    let _ = mv_core::write_widget_snapshot_file(&widget_path, &snapshot);
    Ok(snapshot)
}

#[tauri::command]
fn get_notification_settings(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<NotificationSettings, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.get_notification_settings()
}

#[tauri::command]
fn save_notification_settings(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    settings: NotificationSettings,
) -> Result<NotificationSettings, AppError> {
    let (store, _) = open_store(&app, &state)?;
    store.save_notification_settings(&settings)
}

#[tauri::command]
fn evaluate_notification_policy(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    category: NotificationCategory,
    local_hour: u8,
    local_minute: u8,
    system_dnd_active: bool,
    locale: Option<String>,
) -> Result<NotificationEvaluation, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let settings = store.get_notification_settings()?;
    let sent_today = store.non_crisis_notifications_sent_today()?;
    Ok(mv_core::evaluate_notification_localized(
        &settings,
        category,
        local_hour,
        local_minute,
        system_dnd_active,
        sent_today,
        None,
        locale.as_deref().unwrap_or("en"),
    ))
}

#[tauri::command]
fn get_widget_snapshot(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<WidgetSnapshot, AppError> {
    let (store, _) = open_store(&app, &state)?;
    publish_widget_snapshot(&app, &store)
}

#[tauri::command]
async fn register_push_token(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    platform: String,
    token: String,
    critical_alerts_granted: bool,
) -> Result<bool, AppError> {
    let (store, _) = open_store(&app, &state)?;
    let device_id = store.get_or_create_device_id()?;
    let client = resolve_sync_client(&store, None)?;
    client
        .register_push_token(
            &store,
            &PushTokenRegistration {
                platform,
                device_id,
                token,
                critical_alerts_granted,
            },
        )
        .await
}

#[tauri::command]
fn run_poc_pipeline(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<PocStatusReport, AppError> {
    let db_path = resolve_db_dir(&app)?.join("moodvoice.db");
    let keys = resolve_vault_keys(&app, &state)?;
    mv_core::run_poc_pipeline(&db_path, &keys.db_key)
}

#[cfg(desktop)]
fn setup_desktop_tray(app: &tauri::App) -> Result<(), Box<dyn std::error::Error>> {
    use tauri::menu::{Menu, MenuItem};
    use tauri::tray::TrayIconBuilder;

    let check_in_item = MenuItem::with_id(app, "check-in", "Quick Voice Check-In", true, None::<&str>)?;
    let home_item = MenuItem::with_id(app, "home", "Open Readiness Dashboard", true, None::<&str>)?;
    let crisis_item = MenuItem::with_id(app, "crisis", "Immediate Support (Crisis)", true, None::<&str>)?;
    let quit_item = MenuItem::with_id(app, "quit", "Quit MoodVoice", true, None::<&str>)?;
    let menu = Menu::with_items(app, &[&check_in_item, &home_item, &crisis_item, &quit_item])?;

    let mut builder = TrayIconBuilder::with_id("moodvoice-tray")
        .menu(&menu)
        .tooltip("MoodVoice — Quiet Emotional Coach")
        .on_menu_event(|app_handle, event| {
            let route = match event.id.as_ref() {
                "check-in" => Some("/check-in"),
                "home" => Some("/"),
                "crisis" => Some("/crisis"),
                "quit" => {
                    app_handle.exit(0);
                    None
                }
                _ => None,
            };
            if let Some(path) = route {
                if let Some(window) = app_handle.get_webview_window("main") {
                    let _ = window.show();
                    let _ = window.set_focus();
                }
                let _ = app_handle.emit("moodvoice://navigate", path);
            }
        });

    if let Some(icon) = app.default_window_icon() {
        builder = builder.icon(icon.clone());
    }
    let _ = builder.build(app)?;
    Ok(())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    #[allow(unused_mut)]
    let mut builder = tauri::Builder::default()
        .manage(AppSessionState::default())
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_notification::init());

    #[cfg(mobile)]
    {
        builder = builder.plugin(tauri_plugin_biometric::init());
    }

    builder
        .setup(|_app| {
            #[cfg(desktop)]
            if let Err(err) = setup_desktop_tray(_app) {
                tracing::warn!("Desktop system tray unavailable in current environment: {err}");
            }
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            bootstrap_app_state,
            setup_pin_auth,
            setup_biometric_auth,
            verify_pin_auth,
            complete_biometric_unlock,
            lock_session,
            complete_onboarding,
            save_biometric_consent,
            get_latest_consent,
            save_research_consent,
            get_trusted_contacts,
            save_trusted_contacts,
            skip_trusted_circle,
            acknowledge_disclaimers,
            get_crisis_hotlines,
            start_native_recording,
            poll_recording_status,
            cancel_native_recording,
            discard_pending_audio,
            stop_and_analyze_native_recording,
            analyze_pcm_check_in,
            retry_pending_check_in,
            perform_check_in,
            confirm_check_in,
            get_recent_check_ins,
            get_check_in_history,
            get_cached_pattern_summary,
            get_sync_status,
            cloud_register,
            cloud_login,
            cloud_logout,
            trigger_sync_now,
            get_pattern_intelligence,
            set_tone_preference,
            get_crisis_assessment,
            respond_im_okay,
            complete_post_crisis_followup,
            notify_trusted_circle,
            get_professional_resources,
            get_crisis_audit_logs,
            get_data_ownership_summary,
            export_user_data,
            update_processing_preference,
            delete_all_data,
            get_notification_settings,
            save_notification_settings,
            evaluate_notification_policy,
            get_widget_snapshot,
            register_push_token,
            run_poc_pipeline
        ])
        .run(tauri::generate_context!())
        .expect("error while running MoodVoice Tauri application");
}
