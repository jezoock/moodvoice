use std::path::PathBuf;
use std::sync::Mutex;

use mv_core::{EncryptedStore, KeyProvider, OsKeyProvider, VaultKeys};
use mv_shared::{
    AppBootstrapState, AppError, CheckInRecord, CheckInSubmissionResult, ConsentRecord,
    CrisisHotline, Emotion, PinVerifyResult, PocStatusReport, ProcessingPreference, TrustedContact,
};
use tauri::{AppHandle, Manager, State};

struct AppSessionState {
    is_authenticated: Mutex<bool>,
    vault_keys: Mutex<Option<VaultKeys>>,
}

impl Default for AppSessionState {
    fn default() -> Self {
        Self {
            is_authenticated: Mutex::new(false),
            vault_keys: Mutex::new(None),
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

fn open_store(app: &AppHandle, state: &AppSessionState) -> Result<(EncryptedStore, VaultKeys), AppError> {
    let db_path = resolve_db_dir(app)?.join("moodvoice.db");
    let keys = resolve_vault_keys(app, state)?;
    let store = EncryptedStore::open(&db_path, &keys.db_key)?;
    Ok((store, keys))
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
fn lock_session(state: State<'_, AppSessionState>) -> Result<(), AppError> {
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
fn get_crisis_hotlines(country_code: Option<String>) -> Vec<CrisisHotline> {
    mv_core::crisis_hotlines(country_code.as_deref())
}

#[tauri::command]
fn perform_check_in(
    app: AppHandle,
    state: State<'_, AppSessionState>,
    duration_ms: u32,
) -> Result<CheckInSubmissionResult, AppError> {
    let (store, _) = open_store(&app, &state)?;
    mv_core::perform_edge_check_in(&store, None, 16_000, duration_ms)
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
fn run_poc_pipeline(
    app: AppHandle,
    state: State<'_, AppSessionState>,
) -> Result<PocStatusReport, AppError> {
    let db_path = resolve_db_dir(&app)?.join("moodvoice.db");
    let keys = resolve_vault_keys(&app, &state)?;
    mv_core::run_poc_pipeline(&db_path, &keys.db_key)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .manage(AppSessionState::default())
        .plugin(tauri_plugin_opener::init())
        .invoke_handler(tauri::generate_handler![
            bootstrap_app_state,
            setup_pin_auth,
            verify_pin_auth,
            lock_session,
            complete_onboarding,
            save_biometric_consent,
            save_research_consent,
            get_trusted_contacts,
            save_trusted_contacts,
            skip_trusted_circle,
            acknowledge_disclaimers,
            get_crisis_hotlines,
            perform_check_in,
            confirm_check_in,
            get_recent_check_ins,
            run_poc_pipeline
        ])
        .run(tauri::generate_context!())
        .expect("error while running MoodVoice Tauri application");
}
