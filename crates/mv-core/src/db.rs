use std::path::Path;

use chrono::{DateTime, Utc};
use mv_shared::{
    AppBootstrapState, AppError, AuthMethod, CheckInRecord, ConsentRecord, Emotion,
    EmotionalIntensity, ProcessingPreference, ToneLevel,
};
use rusqlite::{Connection, OptionalExtension, params};

use crate::emotion::calculate_baseline;

/// AES-256 SQLCipher-encrypted local database (NFR8 / Story 5.6).
pub struct EncryptedStore {
    conn: Connection,
}

impl EncryptedStore {
    /// Opens (or creates) an encrypted SQLCipher database at `path` using `key`.
    pub fn open(path: &Path, key: &str) -> Result<Self, AppError> {
        if key.is_empty() {
            return Err(AppError::Storage("Encryption key must not be empty".to_string()));
        }
        if let Some(parent) = path.parent()
            && !parent.as_os_str().is_empty()
        {
            std::fs::create_dir_all(parent)
                .map_err(|e| AppError::Storage(format!("Failed to create DB dir: {e}")))?;
        }

        let conn = Connection::open(path)
            .map_err(|e| AppError::Storage(format!("Failed to open SQLCipher DB: {e}")))?;
        Self::configure_cipher(&conn, key)?;
        Self::run_migrations(&conn)?;
        Ok(Self { conn })
    }

    /// Opens an in-memory encrypted SQLCipher database (for unit tests).
    pub fn open_in_memory(key: &str) -> Result<Self, AppError> {
        let conn = Connection::open_in_memory()
            .map_err(|e| AppError::Storage(format!("Failed to open in-memory DB: {e}")))?;
        Self::configure_cipher(&conn, key)?;
        Self::run_migrations(&conn)?;
        Ok(Self { conn })
    }

    /// Verifies that opening an existing SQLCipher file with `wrong_key` fails as expected.
    pub fn verify_rejects_wrong_key(path: &Path, wrong_key: &str) -> bool {
        let Ok(conn) = Connection::open(path) else {
            return true;
        };
        if Self::configure_cipher(&conn, wrong_key).is_err() {
            return true;
        }
        conn.query_row("SELECT count(*) FROM sqlite_master;", [], |row| {
            row.get::<_, i64>(0)
        })
        .is_err()
    }

    fn configure_cipher(conn: &Connection, key: &str) -> Result<(), AppError> {
        let escaped = key.replace('\'', "''");
        conn.execute_batch(&format!(
            "PRAGMA key = '{escaped}';
             PRAGMA cipher_compatibility = 4;
             PRAGMA foreign_keys = ON;"
        ))
        .map_err(|e| AppError::Storage(format!("SQLCipher configuration failed: {e}")))?;

        // Touch sqlite_master immediately so wrong keys fail fast at open time.
        conn.query_row("SELECT count(*) FROM sqlite_master;", [], |row| {
            row.get::<_, i64>(0)
        })
        .map_err(|_| AppError::Storage("Invalid SQLCipher key or corrupted database".to_string()))?;
        Ok(())
    }

    fn run_migrations(conn: &Connection) -> Result<(), AppError> {
        conn.execute_batch(
            "CREATE TABLE IF NOT EXISTS user_profiles (
                id TEXT PRIMARY KEY NOT NULL,
                auth_method TEXT NOT NULL,
                pin_hash TEXT,
                created_at TEXT NOT NULL,
                last_auth_at TEXT,
                failed_attempts INTEGER NOT NULL DEFAULT 0,
                locked_until TEXT
            );

            CREATE TABLE IF NOT EXISTS app_flags (
                key TEXT PRIMARY KEY NOT NULL,
                value TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS consent_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                processing_preference TEXT NOT NULL,
                granted_at TEXT NOT NULL,
                version INTEGER NOT NULL DEFAULT 1,
                sync_status TEXT NOT NULL DEFAULT 'pending',
                user_id TEXT,
                synced_at TEXT
            );

            CREATE TABLE IF NOT EXISTS check_in_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                readiness_score INTEGER NOT NULL,
                emotion_detected TEXT NOT NULL,
                processing_type TEXT NOT NULL,
                duration_ms INTEGER NOT NULL,
                timestamp TEXT NOT NULL,
                coach_response TEXT NOT NULL,
                secondary_emotions TEXT NOT NULL DEFAULT '[]',
                intensity TEXT NOT NULL DEFAULT 'moderate',
                confidence REAL NOT NULL DEFAULT 0.7,
                confirmed_emotion TEXT,
                is_confirmed INTEGER NOT NULL DEFAULT 0,
                was_corrected INTEGER NOT NULL DEFAULT 0,
                user_notes TEXT,
                tone_level TEXT NOT NULL DEFAULT 'standard'
            );

            CREATE TABLE IF NOT EXISTS trusted_circle_blobs (
                id TEXT PRIMARY KEY NOT NULL,
                encrypted_payload TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS sync_queue (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                entity_type TEXT NOT NULL,
                entity_id TEXT NOT NULL,
                payload_json TEXT NOT NULL,
                created_at TEXT NOT NULL,
                retry_count INTEGER NOT NULL DEFAULT 0
            );",
        )
        .map_err(|e| AppError::Storage(format!("Migration failed: {e}")))
    }

    pub fn set_flag(&self, key: &str, value: &str) -> Result<(), AppError> {
        let now = Utc::now().to_rfc3339();
        self.conn
            .execute(
                "INSERT INTO app_flags (key, value, updated_at) VALUES (?1, ?2, ?3)
                 ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at",
                params![key, value, now],
            )
            .map_err(|e| AppError::Storage(format!("Failed to set flag {key}: {e}")))?;
        Ok(())
    }

    pub fn get_flag(&self, key: &str) -> Result<Option<String>, AppError> {
        self.conn
            .query_row(
                "SELECT value FROM app_flags WHERE key = ?1",
                params![key],
                |row| row.get::<_, String>(0),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to read flag {key}: {e}")))
    }

    pub fn save_consent(&self, pref: ProcessingPreference) -> Result<ConsentRecord, AppError> {
        let now = Utc::now();
        self.conn
            .execute(
                "INSERT INTO consent_records (processing_preference, granted_at, version, sync_status)
                 VALUES (?1, ?2, 1, 'pending')",
                params![pref.as_str(), now.to_rfc3339()],
            )
            .map_err(|e| AppError::Storage(format!("Failed to save consent: {e}")))?;

        let id = self.conn.last_insert_rowid();
        Ok(ConsentRecord {
            id,
            processing_preference: pref,
            granted_at: now,
            version: 1,
            sync_status: "pending".to_string(),
        })
    }

    pub fn latest_consent(&self) -> Result<Option<ConsentRecord>, AppError> {
        self.conn
            .query_row(
                "SELECT id, processing_preference, granted_at, version, sync_status
                 FROM consent_records ORDER BY id DESC LIMIT 1",
                [],
                |row| {
                    let pref_str: String = row.get(1)?;
                    let granted_str: String = row.get(2)?;
                    let pref = if pref_str == "cloud" {
                        ProcessingPreference::Cloud
                    } else {
                        ProcessingPreference::Edge
                    };
                    let granted_at = DateTime::parse_from_rfc3339(&granted_str)
                        .map(|d| d.with_timezone(&Utc))
                        .unwrap_or_else(|_| Utc::now());
                    Ok(ConsentRecord {
                        id: row.get(0)?,
                        processing_preference: pref,
                        granted_at,
                        version: row.get::<_, i64>(3)? as u32,
                        sync_status: row.get(4)?,
                    })
                },
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to load consent: {e}")))
    }

    pub fn insert_check_in(&self, record: &CheckInRecord) -> Result<CheckInRecord, AppError> {
        let secondary_json = serde_json::to_string(&record.secondary_emotions)
            .map_err(|e| AppError::Storage(format!("Failed to serialize secondary emotions: {e}")))?;

        self.conn
            .execute(
                "INSERT INTO check_in_records (
                    readiness_score, emotion_detected, processing_type, duration_ms,
                    timestamp, coach_response, secondary_emotions, intensity, confidence,
                    confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14)",
                params![
                    record.readiness_score as i64,
                    record.emotion_detected.as_str(),
                    record.processing_type.as_str(),
                    record.duration_ms as i64,
                    record.timestamp.to_rfc3339(),
                    record.coach_response,
                    secondary_json,
                    record.intensity.as_str(),
                    record.confidence,
                    record.confirmed_emotion.map(|e| e.as_str()),
                    i32::from(record.is_confirmed),
                    i32::from(record.was_corrected),
                    record.user_notes,
                    record.tone_level.as_str(),
                ],
            )
            .map_err(|e| AppError::Storage(format!("Failed to insert check-in: {e}")))?;

        let mut saved = record.clone();
        saved.id = self.conn.last_insert_rowid();
        Ok(saved)
    }

    pub fn recent_check_ins(&self, limit: usize) -> Result<Vec<CheckInRecord>, AppError> {
        let mut stmt = self
            .conn
            .prepare(
                "SELECT id, readiness_score, emotion_detected, processing_type, duration_ms,
                        timestamp, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 FROM check_in_records
                 ORDER BY id DESC
                 LIMIT ?1",
            )
            .map_err(|e| AppError::Storage(format!("Failed to prepare check-in query: {e}")))?;

        let rows = stmt
            .query_map(params![limit as i64], |row| {
                let emotion_str: String = row.get(2)?;
                let proc_str: String = row.get(3)?;
                let ts_str: String = row.get(5)?;
                let sec_json: String = row.get(7)?;
                let intensity_str: String = row.get(8)?;
                let confirmed_str: Option<String> = row.get(10)?;
                let tone_str: String = row.get(14)?;

                Ok(CheckInRecord {
                    id: row.get(0)?,
                    readiness_score: row.get::<_, i64>(1)? as u8,
                    emotion_detected: Emotion::from_label(&emotion_str).unwrap_or(Emotion::Mixed),
                    processing_type: if proc_str == "cloud" {
                        ProcessingPreference::Cloud
                    } else {
                        ProcessingPreference::Edge
                    },
                    duration_ms: row.get::<_, i64>(4)? as u32,
                    timestamp: DateTime::parse_from_rfc3339(&ts_str)
                        .map(|d| d.with_timezone(&Utc))
                        .unwrap_or_else(|_| Utc::now()),
                    coach_response: row.get(6)?,
                    secondary_emotions: serde_json::from_str(&sec_json).unwrap_or_default(),
                    intensity: match intensity_str.as_str() {
                        "strong" => EmotionalIntensity::Strong,
                        "mild" => EmotionalIntensity::Mild,
                        _ => EmotionalIntensity::Moderate,
                    },
                    confidence: row.get(9)?,
                    confirmed_emotion: confirmed_str.as_deref().and_then(Emotion::from_label),
                    is_confirmed: row.get::<_, i32>(11)? != 0,
                    was_corrected: row.get::<_, i32>(12)? != 0,
                    user_notes: row.get(13)?,
                    tone_level: match tone_str.as_str() {
                        "neutral" => ToneLevel::Neutral,
                        "clinical" => ToneLevel::Clinical,
                        _ => ToneLevel::Standard,
                    },
                })
            })
            .map_err(|e| AppError::Storage(format!("Failed to fetch check-ins: {e}")))?;

        let mut results = Vec::new();
        for row in rows {
            results.push(
                row.map_err(|e| AppError::Storage(format!("Row decode failed: {e}")))?,
            );
        }
        Ok(results)
    }

    /// Atomic boot snapshot used by Svelte router guards (replaces Flutter's fragile provider chain).
    pub fn bootstrap_state(&self, is_authenticated: bool) -> Result<AppBootstrapState, AppError> {
        let profile: Option<String> = self
            .conn
            .query_row("SELECT auth_method FROM user_profiles LIMIT 1", [], |row| {
                row.get(0)
            })
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to check user profile: {e}")))?;

        let auth_method = profile.as_deref().map(|m| {
            if m == "biometric" {
                AuthMethod::Biometric
            } else {
                AuthMethod::Pin
            }
        });

        let consent = self.latest_consent()?;
        let recent = self.recent_check_ins(7)?;
        let latest_check_in = recent.first().cloned();
        let baseline = latest_check_in
            .as_ref()
            .map(|latest| calculate_baseline(latest.readiness_score, &recent));
        let active_tone = latest_check_in
            .as_ref()
            .map_or(ToneLevel::Standard, |c| c.tone_level);

        Ok(AppBootstrapState {
            has_profile: profile.is_some(),
            auth_method,
            is_authenticated,
            has_completed_onboarding: self.get_flag("onboarding_done")?.as_deref() == Some("true"),
            has_biometric_consent: consent.is_some(),
            processing_preference: consent.map(|c| c.processing_preference),
            has_research_consent_choice: self.get_flag("research_consent")?.is_some(),
            has_trusted_circle_setup: self.get_flag("trusted_circle_state")?.is_some(),
            has_acknowledged_disclaimers: self.get_flag("disclaimers_ack")?.as_deref()
                == Some("true"),
            has_completed_first_check_in: !recent.is_empty(),
            active_tone,
            latest_check_in,
            baseline,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::emotion::build_check_in_record;
    use crate::emotion::EmotionDetectionResult;
    use std::collections::BTreeMap;
    use tempfile::tempdir;

    #[test]
    fn sqlcipher_encrypts_file_and_rejects_wrong_key() {
        let dir = tempdir().expect("tempdir");
        let db_path = dir.path().join("moodvoice_encrypted.db");
        let key = "test-aes256-passphrase-moodvoice";

        {
            let store = EncryptedStore::open(&db_path, key).expect("open encrypted db");
            store
                .save_consent(ProcessingPreference::Edge)
                .expect("save consent");

            let mut all = BTreeMap::new();
            all.insert("calm".to_string(), 0.84);
            let detection = EmotionDetectionResult {
                primary_emotion: Emotion::Calm,
                confidence: 0.84,
                all_emotions: all,
            };
            let rec = build_check_in_record(&detection, ProcessingPreference::Edge, 1500);
            store.insert_check_in(&rec).expect("insert check-in");
        }

        // Raw file bytes must NOT contain plaintext SQLite header or plaintext strings!
        let raw_bytes = std::fs::read(&db_path).expect("read db bytes");
        assert!(
            !raw_bytes.starts_with(b"SQLite format 3\0"),
            "Database file must be encrypted by SQLCipher, not plaintext SQLite"
        );
        assert!(
            EncryptedStore::verify_rejects_wrong_key(&db_path, "incorrect-key"),
            "Wrong key must fail to open SQLCipher DB"
        );

        // Correct key reads back intact
        let reopened = EncryptedStore::open(&db_path, key).expect("reopen with right key");
        let check_ins = reopened.recent_check_ins(5).expect("read check-ins");
        assert_eq!(check_ins.len(), 1);
        assert_eq!(check_ins[0].emotion_detected, Emotion::Calm);
        assert_eq!(check_ins[0].readiness_score, 7);
    }
}
