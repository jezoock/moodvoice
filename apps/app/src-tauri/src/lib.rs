use std::path::PathBuf;

use mv_core::EncryptedStore;
use mv_shared::{AppBootstrapState, AppError, PocStatusReport, ProcessingPreference};
use tauri::{AppHandle, Manager};

/// Resolves the app's local encrypted SQLCipher database path.
fn resolve_db_path(app: &AppHandle) -> Result<PathBuf, AppError> {
    let dir = app
        .path()
        .app_data_dir()
        .map_err(|e| AppError::Storage(format!("Failed to resolve app_data_dir: {e}")))?;
    Ok(dir.join("moodvoice.db"))
}

/// Phase 0 development key provider (Phase 1 replaces this with OS Keychain / Android Keystore).
fn resolve_dev_db_key() -> String {
    std::env::var("MOODVOICE_DB_KEY")
        .unwrap_or_else(|_| "moodvoice-phase0-dev-sqlcipher-key".to_string())
}

#[tauri::command]
fn bootstrap_app_state(app: AppHandle) -> Result<AppBootstrapState, AppError> {
    let db_path = resolve_db_path(&app)?;
    let store = EncryptedStore::open(&db_path, &resolve_dev_db_key())?;
    store.bootstrap_state(true)
}

#[tauri::command]
fn save_biometric_consent(
    app: AppHandle,
    preference: ProcessingPreference,
) -> Result<mv_shared::ConsentRecord, AppError> {
    let db_path = resolve_db_path(&app)?;
    let store = EncryptedStore::open(&db_path, &resolve_dev_db_key())?;
    store.save_consent(preference)
}

#[tauri::command]
fn run_poc_pipeline(app: AppHandle) -> Result<PocStatusReport, AppError> {
    let db_path = resolve_db_path(&app)?;
    mv_core::run_poc_pipeline(&db_path, &resolve_dev_db_key())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .invoke_handler(tauri::generate_handler![
            bootstrap_app_state,
            save_biometric_consent,
            run_poc_pipeline
        ])
        .run(tauri::generate_context!())
        .expect("error while running MoodVoice Tauri application");
}
