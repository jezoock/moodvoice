use std::path::Path;
use std::sync::{Mutex, MutexGuard};

use chrono::{DateTime, Duration, Utc};
use mv_shared::{
    AppBootstrapState, AppError, AuthMethod, CheckInRecord, ConsentRecord, Emotion,
    EmotionalIntensity, PinVerifyResult, ProcessingPreference, ToneLevel, TrustedContact,
};
use rusqlite::{Connection, OptionalExtension, params};
use uuid::Uuid;

use crate::crypto::{decrypt_trusted_circle, encrypt_trusted_circle, hash_pin, verify_pin};
use crate::emotion::calculate_baseline;

const MAX_PIN_ATTEMPTS: u32 = 5;
const LOCKOUT_MINUTES: i64 = 5;
const MAX_TRUSTED_CONTACTS: usize = 5;
const TRUSTED_CIRCLE_BLOB_ID: &str = "primary";

/// AES-256 SQLCipher-encrypted local database (NFR8 / Story 5.6).
/// Wraps `rusqlite::Connection` in a `Mutex` so `EncryptedStore` is `Send + Sync`
/// and safe to borrow across async boundaries without holding locks over `.await`.
pub struct EncryptedStore {
    conn: Mutex<Connection>,
}

impl EncryptedStore {
    fn conn(&self) -> Result<MutexGuard<'_, Connection>, AppError> {
        self.conn
            .lock()
            .map_err(|_| AppError::Storage("Database connection lock poisoned".to_string()))
    }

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
        Ok(Self {
            conn: Mutex::new(conn),
        })
    }

    /// Opens an in-memory encrypted SQLCipher database (for unit tests).
    pub fn open_in_memory(key: &str) -> Result<Self, AppError> {
        let conn = Connection::open_in_memory()
            .map_err(|e| AppError::Storage(format!("Failed to open in-memory DB: {e}")))?;
        Self::configure_cipher(&conn, key)?;
        Self::run_migrations(&conn)?;
        Ok(Self {
            conn: Mutex::new(conn),
        })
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
        let conn = self.conn()?;
        conn.execute(
            "INSERT INTO app_flags (key, value, updated_at) VALUES (?1, ?2, ?3)
             ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at",
            params![key, value, now],
        )
        .map_err(|e| AppError::Storage(format!("Failed to set flag {key}: {e}")))?;
        Ok(())
    }

    pub fn get_flag(&self, key: &str) -> Result<Option<String>, AppError> {
        let conn = self.conn()?;
        conn.query_row(
            "SELECT value FROM app_flags WHERE key = ?1",
            params![key],
            |row| row.get::<_, String>(0),
        )
        .optional()
        .map_err(|e| AppError::Storage(format!("Failed to read flag {key}: {e}")))
    }

    pub fn save_consent(&self, pref: ProcessingPreference) -> Result<ConsentRecord, AppError> {
        let now = Utc::now();
        let conn = self.conn()?;
        conn.execute(
            "INSERT INTO consent_records (processing_preference, granted_at, version, sync_status)
             VALUES (?1, ?2, 1, 'pending')",
            params![pref.as_str(), now.to_rfc3339()],
        )
        .map_err(|e| AppError::Storage(format!("Failed to save consent: {e}")))?;

        let id = conn.last_insert_rowid();
        Ok(ConsentRecord {
            id,
            processing_preference: pref,
            granted_at: now,
            version: 1,
            sync_status: "pending".to_string(),
        })
    }

    pub fn latest_consent(&self) -> Result<Option<ConsentRecord>, AppError> {
        let conn = self.conn()?;
        conn.query_row(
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

        let conn = self.conn()?;
        conn.execute(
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
        saved.id = conn.last_insert_rowid();
        Ok(saved)
    }

    pub fn recent_check_ins(&self, limit: usize) -> Result<Vec<CheckInRecord>, AppError> {
        let conn = self.conn()?;
        let mut stmt = conn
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

    /// Creates a local user profile secured with an Argon2id PIN hash (Story 1.2).
    pub fn setup_pin_auth(&self, pin: &str) -> Result<String, AppError> {
        let pin_hash = hash_pin(pin)?;
        let id = Uuid::new_v4().to_string();
        let now = Utc::now().to_rfc3339();

        let conn = self.conn()?;
        conn.execute("DELETE FROM user_profiles", [])
            .map_err(|e| AppError::Storage(format!("Failed to reset profile: {e}")))?;
        conn.execute(
            "INSERT INTO user_profiles (id, auth_method, pin_hash, created_at, last_auth_at, failed_attempts)
             VALUES (?1, 'pin', ?2, ?3, ?3, 0)",
            params![id, pin_hash, now],
        )
        .map_err(|e| AppError::Storage(format!("Failed to create PIN profile: {e}")))?;
        Ok(id)
    }

    /// Creates a local user profile configured for native biometric auth (Story 1.2).
    pub fn setup_biometric_auth(&self) -> Result<String, AppError> {
        let id = Uuid::new_v4().to_string();
        let now = Utc::now().to_rfc3339();
        let conn = self.conn()?;
        conn.execute("DELETE FROM user_profiles", [])
            .map_err(|e| AppError::Storage(format!("Failed to reset profile: {e}")))?;
        conn.execute(
            "INSERT INTO user_profiles (id, auth_method, pin_hash, created_at, last_auth_at, failed_attempts)
             VALUES (?1, 'biometric', NULL, ?2, ?2, 0)",
            params![id, now],
        )
        .map_err(|e| AppError::Storage(format!("Failed to create biometric profile: {e}")))?;
        Ok(id)
    }

    /// Verifies a PIN with rate-limiting lockout after 5 consecutive failures (Story 1.2).
    pub fn verify_pin_auth(&self, pin: &str) -> Result<PinVerifyResult, AppError> {
        type ProfileRow = (String, Option<String>, i64, Option<String>);
        let row: Option<ProfileRow> = {
            let conn = self.conn()?;
            conn.query_row(
                "SELECT id, pin_hash, failed_attempts, locked_until FROM user_profiles LIMIT 1",
                [],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?, r.get(3)?)),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to query profile: {e}")))?
        };

        let (id, pin_hash_opt, failed_attempts, locked_until_str) =
            row.ok_or_else(|| AppError::Auth("No local profile configured".to_string()))?;

        let now = Utc::now();
        if let Some(lock_str) = locked_until_str
            && let Ok(parsed) = DateTime::parse_from_rfc3339(&lock_str)
        {
            let locked_utc = parsed.with_timezone(&Utc);
            if locked_utc > now {
                return Ok(PinVerifyResult {
                    authenticated: false,
                    remaining_attempts: 0,
                    locked_until: Some(locked_utc),
                });
            }
        }

        let stored_hash = pin_hash_opt
            .ok_or_else(|| AppError::Auth("Profile does not have a PIN configured".to_string()))?;

        if verify_pin(pin, &stored_hash)? {
            let conn = self.conn()?;
            conn.execute(
                "UPDATE user_profiles SET failed_attempts = 0, locked_until = NULL, last_auth_at = ?1 WHERE id = ?2",
                params![now.to_rfc3339(), id],
            )
            .map_err(|e| AppError::Storage(format!("Failed to update auth timestamp: {e}")))?;
            return Ok(PinVerifyResult {
                authenticated: true,
                remaining_attempts: MAX_PIN_ATTEMPTS,
                locked_until: None,
            });
        }

        let next_attempts = (failed_attempts as u32).saturating_add(1);
        let locked_until = if next_attempts >= MAX_PIN_ATTEMPTS {
            Some(now + Duration::minutes(LOCKOUT_MINUTES))
        } else {
            None
        };
        let remaining = MAX_PIN_ATTEMPTS.saturating_sub(next_attempts);

        let conn = self.conn()?;
        conn.execute(
            "UPDATE user_profiles SET failed_attempts = ?1, locked_until = ?2 WHERE id = ?3",
            params![
                next_attempts as i64,
                locked_until.map(|d| d.to_rfc3339()),
                id
            ],
        )
        .map_err(|e| AppError::Storage(format!("Failed to record failed attempt: {e}")))?;

        Ok(PinVerifyResult {
            authenticated: false,
            remaining_attempts: remaining,
            locked_until,
        })
    }

    pub fn complete_onboarding(&self) -> Result<(), AppError> {
        self.set_flag("onboarding_done", "true")
    }

    /// Saves optional research data contribution choice (Story 1.5 / FR35).
    pub fn save_research_consent(&self, opted_in: bool) -> Result<(), AppError> {
        let value = if opted_in { "opted_in" } else { "opted_out" };
        self.set_flag("research_consent", value)?;
        self.enqueue_sync("research_consent", "primary", &format!(r#"{{"choice":"{value}"}}"#))
    }

    /// Saves Trusted Circle contacts encrypted with a dedicated AES-256-GCM key (Story 1.6 / NFR13).
    pub fn save_trusted_contacts(
        &self,
        contacts: &[TrustedContact],
        tc_key: &[u8; 32],
    ) -> Result<(), AppError> {
        if contacts.len() > MAX_TRUSTED_CONTACTS {
            return Err(AppError::Validation(format!(
                "Maximum of {MAX_TRUSTED_CONTACTS} trusted contacts allowed"
            )));
        }

        if contacts.is_empty() {
            {
                let conn = self.conn()?;
                conn.execute(
                    "DELETE FROM trusted_circle_blobs WHERE id = ?1",
                    params![TRUSTED_CIRCLE_BLOB_ID],
                )
                .map_err(|e| AppError::Storage(format!("Failed to clear trusted contacts: {e}")))?;
            }
            return self.set_flag("trusted_circle_state", "skipped");
        }

        let json = serde_json::to_vec(contacts)
            .map_err(|e| AppError::Storage(format!("Failed to serialize contacts: {e}")))?;
        let encrypted = encrypt_trusted_circle(&json, tc_key)?;
        let now = Utc::now().to_rfc3339();

        {
            let conn = self.conn()?;
            conn.execute(
                "INSERT INTO trusted_circle_blobs (id, encrypted_payload, updated_at)
                 VALUES (?1, ?2, ?3)
                 ON CONFLICT(id) DO UPDATE SET encrypted_payload = excluded.encrypted_payload, updated_at = excluded.updated_at",
                params![TRUSTED_CIRCLE_BLOB_ID, encrypted, now],
            )
            .map_err(|e| AppError::Storage(format!("Failed to store trusted circle: {e}")))?;
        }
        self.set_flag("trusted_circle_state", "complete")
    }

    pub fn skip_trusted_circle(&self) -> Result<(), AppError> {
        self.set_flag("trusted_circle_state", "skipped")
    }

    /// Decrypts Trusted Circle contacts using the separate AES-256-GCM key (NFR13).
    pub fn get_trusted_contacts(&self, tc_key: &[u8; 32]) -> Result<Vec<TrustedContact>, AppError> {
        let blob: Option<String> = {
            let conn = self.conn()?;
            conn.query_row(
                "SELECT encrypted_payload FROM trusted_circle_blobs WHERE id = ?1",
                params![TRUSTED_CIRCLE_BLOB_ID],
                |row| row.get(0),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to read trusted circle: {e}")))?
        };

        let Some(encoded) = blob else {
            return Ok(Vec::new());
        };
        let plaintext = decrypt_trusted_circle(&encoded, tc_key)?;
        serde_json::from_slice(&plaintext)
            .map_err(|e| AppError::Storage(format!("Failed to decode trusted contacts: {e}")))
    }

    /// Records wellness disclaimer acknowledgment with UTC timestamp (Story 1.7).
    pub fn acknowledge_disclaimers(&self) -> Result<(), AppError> {
        self.set_flag("disclaimers_ack", "true")?;
        self.enqueue_sync(
            "disclaimers_ack",
            "primary",
            &format!(r#"{{"acknowledgedAt":"{}"}}"#, Utc::now().to_rfc3339()),
        )
    }

    /// Confirms or corrects a check-in's detected emotion and optional note (Story 2.5).
    pub fn confirm_check_in(
        &self,
        check_in_id: i64,
        confirmed_emotion: Emotion,
        notes: Option<String>,
    ) -> Result<(), AppError> {
        let sanitized_notes = notes.map(|n| n.trim().chars().take(200).collect::<String>());
        let conn = self.conn()?;
        let original: Option<String> = conn
            .query_row(
                "SELECT emotion_detected FROM check_in_records WHERE id = ?1",
                params![check_in_id],
                |r| r.get(0),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to load check-in: {e}")))?;

        let original_label = original
            .ok_or_else(|| AppError::Validation(format!("Check-in {check_in_id} not found")))?;
        let was_corrected = original_label != confirmed_emotion.as_str();

        conn.execute(
            "UPDATE check_in_records
             SET confirmed_emotion = ?1, is_confirmed = 1, was_corrected = ?2, user_notes = ?3
             WHERE id = ?4",
            params![
                confirmed_emotion.as_str(),
                i32::from(was_corrected),
                sanitized_notes,
                check_in_id
            ],
        )
        .map_err(|e| AppError::Storage(format!("Failed to confirm check-in: {e}")))?;
        Ok(())
    }

    fn enqueue_sync(
        &self,
        entity_type: &str,
        entity_id: &str,
        payload_json: &str,
    ) -> Result<(), AppError> {
        let conn = self.conn()?;
        conn.execute(
            "INSERT INTO sync_queue (entity_type, entity_id, payload_json, created_at)
             VALUES (?1, ?2, ?3, ?4)",
            params![entity_type, entity_id, payload_json, Utc::now().to_rfc3339()],
        )
        .map_err(|e| AppError::Storage(format!("Failed to enqueue sync op: {e}")))?;
        Ok(())
    }

    /// Atomic boot snapshot used by Svelte router guards (replaces Flutter's fragile provider chain).
    pub fn bootstrap_state(&self, is_authenticated: bool) -> Result<AppBootstrapState, AppError> {
        let profile: Option<String> = {
            let conn = self.conn()?;
            conn.query_row("SELECT auth_method FROM user_profiles LIMIT 1", [], |row| {
                row.get(0)
            })
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to check user profile: {e}")))?
        };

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

    #[test]
    fn pin_auth_locks_out_after_five_failed_attempts() {
        let store = EncryptedStore::open_in_memory("test-db-key").expect("mem db");
        store.setup_pin_auth("135790").expect("setup pin");

        for attempt in 1..=5 {
            let res = store.verify_pin_auth("000000").expect("verify bad pin");
            assert!(!res.authenticated);
            assert_eq!(res.remaining_attempts, 5 - attempt);
            if attempt == 5 {
                assert!(res.locked_until.is_some());
            }
        }

        // Even correct PIN is blocked during active lockout
        let blocked = store.verify_pin_auth("135790").expect("blocked verify");
        assert!(!blocked.authenticated);
        assert!(blocked.locked_until.is_some());
    }

    #[test]
    fn epic1_full_funnel_persists_flags_and_separate_key_trusted_circle() {
        let store = EncryptedStore::open_in_memory("test-db-key").expect("mem db");
        let tc_key = [0x5Au8; 32];
        let wrong_tc_key = [0x11u8; 32];

        let boot0 = store.bootstrap_state(false).expect("boot0");
        assert!(!boot0.has_profile);

        store.setup_pin_auth("246810").expect("setup pin");
        assert!(store.verify_pin_auth("246810").expect("verify").authenticated);
        store.complete_onboarding().expect("onboarding");
        store.save_consent(ProcessingPreference::Edge).expect("bipa consent");
        store.save_research_consent(false).expect("research opt-out");

        let contact = TrustedContact {
            id: Uuid::new_v4(),
            name: "Maya".to_string(),
            phone: "+33612345678".to_string(),
            relationship: "Sister".to_string(),
            notification_tier: "crisis_only".to_string(),
        };
        store
            .save_trusted_contacts(std::slice::from_ref(&contact), &tc_key)
            .expect("save trusted contacts");

        let loaded = store.get_trusted_contacts(&tc_key).expect("decrypt contacts");
        assert_eq!(loaded.len(), 1);
        assert_eq!(loaded[0].name, "Maya");
        assert!(store.get_trusted_contacts(&wrong_tc_key).is_err());

        store.acknowledge_disclaimers().expect("disclaimers");
        let submission =
            crate::perform_edge_check_in(&store, None, 16_000, 1200).expect("first check-in");
        store
            .confirm_check_in(
                submission.record.id,
                Emotion::Focused,
                Some("Felt clear after morning walk".to_string()),
            )
            .expect("confirm check-in");

        let boot_done = store.bootstrap_state(true).expect("boot done");
        assert!(boot_done.has_profile);
        assert!(boot_done.is_authenticated);
        assert!(boot_done.has_completed_onboarding);
        assert!(boot_done.has_biometric_consent);
        assert!(boot_done.has_research_consent_choice);
        assert!(boot_done.has_trusted_circle_setup);
        assert!(boot_done.has_acknowledged_disclaimers);
        assert!(boot_done.has_completed_first_check_in);
        let latest = boot_done.latest_check_in.expect("latest check-in");
        assert!(latest.is_confirmed);
        assert_eq!(latest.confirmed_emotion, Some(Emotion::Focused));
    }
}
