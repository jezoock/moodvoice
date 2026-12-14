use std::collections::HashMap;
use std::path::Path;
use std::sync::{Mutex, MutexGuard};

use chrono::{DateTime, Duration, Utc};
use mv_shared::{
    AppBootstrapState, AppError, AuthMethod, AuthTokensResponse, CachedPatternSummary,
    CheckInRecord, ConsentRecord, CrisisAuditEntry, CrisisHotline, CrisisSeverity,
    DataExportBundle, DataOwnershipSummary, Emotion, EmotionalIntensity, NotificationCategory,
    NotificationSettings, PinVerifyResult, ProcessingPreference, SyncConsentEvent,
    SyncPreferenceUpdate, ToneLevel, TonePreference, TrustedContact,
};
use rusqlite::{Connection, OptionalExtension, Row, params};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::crisis::assess_crisis_state;
use crate::crypto::{decrypt_trusted_circle, encrypt_trusted_circle, hash_pin, verify_pin};
use crate::emotion::calculate_baseline;
use crate::hotlines::crisis_hotlines;

const MAX_PIN_ATTEMPTS: u32 = 5;
const LOCKOUT_MINUTES: i64 = 5;
const MAX_TRUSTED_CONTACTS: usize = 5;
const TRUSTED_CIRCLE_BLOB_ID: &str = "primary";

/// Encrypted-at-rest cloud sync session stored inside SQLCipher (NFR8 / NFR12).
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CloudSession {
    pub user_id: Uuid,
    pub email: String,
    pub access_token: String,
    pub refresh_token: String,
    pub access_expires_at: DateTime<Utc>,
    pub refresh_expires_at: DateTime<Utc>,
    pub api_url: String,
}

impl CloudSession {
    pub fn from_tokens(tokens: &AuthTokensResponse, api_url: &str) -> Self {
        Self {
            user_id: tokens.user_id,
            email: tokens.email.clone(),
            access_token: tokens.access_token.clone(),
            refresh_token: tokens.refresh_token.clone(),
            access_expires_at: tokens.access_expires_at,
            refresh_expires_at: tokens.refresh_expires_at,
            api_url: api_url.to_string(),
        }
    }
}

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
                client_uuid TEXT,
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
                tone_level TEXT NOT NULL DEFAULT 'standard',
                synced_at TEXT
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
            );

            CREATE TABLE IF NOT EXISTS cloud_sessions (
                id TEXT PRIMARY KEY NOT NULL,
                payload_json TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS cached_hotlines (
                id TEXT PRIMARY KEY NOT NULL,
                payload_json TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS crisis_audit_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                event_type TEXT NOT NULL,
                severity TEXT NOT NULL,
                details TEXT NOT NULL,
                timestamp TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS notification_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                category TEXT NOT NULL,
                is_crisis INTEGER NOT NULL DEFAULT 0,
                sent_at TEXT NOT NULL
            );",
        )
        .map_err(|e| AppError::Storage(format!("Migration failed: {e}")))?;

        // Idempotent column upgrades for databases created in Phase 1/2
        let _ = conn.execute("ALTER TABLE check_in_records ADD COLUMN client_uuid TEXT", []);
        let _ = conn.execute("ALTER TABLE check_in_records ADD COLUMN synced_at TEXT", []);
        let _ = conn.execute(
            "CREATE UNIQUE INDEX IF NOT EXISTS idx_check_in_client_uuid ON check_in_records(client_uuid)",
            [],
        );

        // Seed offline crisis hotlines cache during initial setup (Story 7.7)
        let existing_hotlines: Option<String> = conn
            .query_row(
                "SELECT payload_json FROM cached_hotlines WHERE id = 'primary'",
                [],
                |r| r.get(0),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to check cached hotlines: {e}")))?;
        if existing_hotlines.is_none() {
            let defaults = crisis_hotlines(None);
            let json = serde_json::to_string(&defaults).unwrap_or_else(|_| "[]".to_string());
            conn.execute(
                "INSERT INTO cached_hotlines (id, payload_json, updated_at) VALUES ('primary', ?1, ?2)",
                params![json, Utc::now().to_rfc3339()],
            )
            .map_err(|e| AppError::Storage(format!("Failed to seed cached hotlines: {e}")))?;
        }
        Ok(())
    }

    fn decode_check_in_row(row: &Row<'_>) -> rusqlite::Result<CheckInRecord> {
        let uuid_opt: Option<String> = row.get(1)?;
        let emotion_str: String = row.get(3)?;
        let proc_str: String = row.get(4)?;
        let ts_str: String = row.get(6)?;
        let sec_json: String = row.get(8)?;
        let intensity_str: String = row.get(9)?;
        let confirmed_str: Option<String> = row.get(11)?;
        let tone_str: String = row.get(15)?;

        let client_uuid = uuid_opt
            .as_deref()
            .and_then(|s| Uuid::parse_str(s).ok())
            .unwrap_or_else(Uuid::new_v4);

        Ok(CheckInRecord {
            id: row.get(0)?,
            client_uuid,
            readiness_score: row.get::<_, i64>(2)? as u8,
            emotion_detected: Emotion::from_label(&emotion_str).unwrap_or(Emotion::Mixed),
            processing_type: if proc_str == "cloud" {
                ProcessingPreference::Cloud
            } else {
                ProcessingPreference::Edge
            },
            duration_ms: row.get::<_, i64>(5)? as u32,
            timestamp: DateTime::parse_from_rfc3339(&ts_str)
                .map(|d| d.with_timezone(&Utc))
                .unwrap_or_else(|_| Utc::now()),
            coach_response: row.get(7)?,
            secondary_emotions: serde_json::from_str(&sec_json).unwrap_or_default(),
            intensity: match intensity_str.as_str() {
                "strong" => EmotionalIntensity::Strong,
                "mild" => EmotionalIntensity::Mild,
                _ => EmotionalIntensity::Moderate,
            },
            confidence: row.get(10)?,
            confirmed_emotion: confirmed_str.as_deref().and_then(Emotion::from_label),
            is_confirmed: row.get::<_, i32>(12)? != 0,
            was_corrected: row.get::<_, i32>(13)? != 0,
            user_notes: row.get(14)?,
            tone_level: match tone_str.as_str() {
                "neutral" => ToneLevel::Neutral,
                "clinical" => ToneLevel::Clinical,
                _ => ToneLevel::Standard,
            },
        })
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
        let id = {
            let conn = self.conn()?;
            conn.execute(
                "INSERT INTO consent_records (processing_preference, granted_at, version, sync_status)
                 VALUES (?1, ?2, 1, 'pending')",
                params![pref.as_str(), now.to_rfc3339()],
            )
            .map_err(|e| AppError::Storage(format!("Failed to save consent: {e}")))?;
            conn.last_insert_rowid()
        };
        let _ = self.set_flag("preferences_updated_at", &now.to_rfc3339());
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
                client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                timestamp, coach_response, secondary_emotions, intensity, confidence,
                confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
             ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14, ?15)",
            params![
                record.client_uuid.to_string(),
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
                "SELECT id, client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                        timestamp, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 FROM check_in_records
                 ORDER BY timestamp DESC, id DESC
                 LIMIT ?1",
            )
            .map_err(|e| AppError::Storage(format!("Failed to prepare check-in query: {e}")))?;

        let rows = stmt
            .query_map(params![limit as i64], Self::decode_check_in_row)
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
        self.set_flag("preferences_updated_at", &Utc::now().to_rfc3339())?;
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
    /// Resets `synced_at = NULL` so updates propagate across devices on the next sync.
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
             SET confirmed_emotion = ?1, is_confirmed = 1, was_corrected = ?2, user_notes = ?3, synced_at = NULL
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

    // --- Phase 3: Cross-Device Sync & Offline Resilience (Epic 7) ---

    pub fn save_cloud_session(&self, session: &CloudSession) -> Result<(), AppError> {
        let json = serde_json::to_string(session)
            .map_err(|e| AppError::Storage(format!("Failed to serialize cloud session: {e}")))?;
        let conn = self.conn()?;
        conn.execute(
            "INSERT INTO cloud_sessions (id, payload_json, updated_at) VALUES ('primary', ?1, ?2)
             ON CONFLICT(id) DO UPDATE SET payload_json = excluded.payload_json, updated_at = excluded.updated_at",
            params![json, Utc::now().to_rfc3339()],
        )
        .map_err(|e| AppError::Storage(format!("Failed to store cloud session: {e}")))?;
        Ok(())
    }

    pub fn load_cloud_session(&self) -> Result<Option<CloudSession>, AppError> {
        let json_opt: Option<String> = {
            let conn = self.conn()?;
            conn.query_row(
                "SELECT payload_json FROM cloud_sessions WHERE id = 'primary'",
                [],
                |row| row.get(0),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to read cloud session: {e}")))?
        };

        match json_opt {
            Some(json) => serde_json::from_str(&json)
                .map(Some)
                .map_err(|e| AppError::Storage(format!("Failed to decode cloud session: {e}"))),
            None => Ok(None),
        }
    }

    pub fn clear_cloud_session(&self) -> Result<(), AppError> {
        let conn = self.conn()?;
        conn.execute("DELETE FROM cloud_sessions WHERE id = 'primary'", [])
            .map_err(|e| AppError::Storage(format!("Failed to clear cloud session: {e}")))?;
        Ok(())
    }

    pub fn get_or_create_device_id(&self) -> Result<String, AppError> {
        if let Some(id) = self.get_flag("device_id")? {
            return Ok(id);
        }
        let id = Uuid::new_v4().to_string();
        self.set_flag("device_id", &id)?;
        Ok(id)
    }

    pub fn unsynced_check_ins(&self) -> Result<Vec<CheckInRecord>, AppError> {
        let conn = self.conn()?;
        let mut stmt = conn
            .prepare(
                "SELECT id, client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                        timestamp, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 FROM check_in_records
                 WHERE synced_at IS NULL
                 ORDER BY timestamp ASC, id ASC",
            )
            .map_err(|e| AppError::Storage(format!("Failed to prepare unsynced query: {e}")))?;

        let rows = stmt
            .query_map([], Self::decode_check_in_row)
            .map_err(|e| AppError::Storage(format!("Failed to fetch unsynced check-ins: {e}")))?;

        let mut results = Vec::new();
        for row in rows {
            results.push(row.map_err(|e| AppError::Storage(format!("Row decode failed: {e}")))?);
        }
        Ok(results)
    }

    pub fn mark_check_ins_synced(&self, uuids: &[Uuid]) -> Result<(), AppError> {
        if uuids.is_empty() {
            return Ok(());
        }
        let now = Utc::now().to_rfc3339();
        let conn = self.conn()?;
        for id in uuids {
            conn.execute(
                "UPDATE check_in_records SET synced_at = ?1 WHERE client_uuid = ?2",
                params![now, id.to_string()],
            )
            .map_err(|e| AppError::Storage(format!("Failed to mark check-in synced: {e}")))?;
        }
        Ok(())
    }

    /// Append-only cross-device merge keyed by `client_uuid` (Story 7.6).
    /// Existing local check-ins are never overwritten or deleted; only confirmations/notes merge.
    pub fn upsert_remote_check_ins(&self, records: &[CheckInRecord]) -> Result<u32, AppError> {
        if records.is_empty() {
            return Ok(0);
        }
        let now = Utc::now().to_rfc3339();
        let conn = self.conn()?;
        let mut merged = 0u32;

        for rec in records {
            let uuid_str = rec.client_uuid.to_string();
            let exists: Option<i64> = conn
                .query_row(
                    "SELECT id FROM check_in_records WHERE client_uuid = ?1",
                    params![uuid_str],
                    |r| r.get(0),
                )
                .optional()
                .map_err(|e| AppError::Storage(format!("Failed to check remote uuid: {e}")))?;

            if let Some(local_id) = exists {
                if rec.is_confirmed {
                    conn.execute(
                        "UPDATE check_in_records
                         SET confirmed_emotion = COALESCE(?1, confirmed_emotion),
                             is_confirmed = 1,
                             was_corrected = MAX(was_corrected, ?2),
                             user_notes = COALESCE(?3, user_notes),
                             synced_at = ?4
                         WHERE id = ?5",
                        params![
                            rec.confirmed_emotion.map(|e| e.as_str()),
                            i32::from(rec.was_corrected),
                            rec.user_notes,
                            now,
                            local_id,
                        ],
                    )
                    .map_err(|e| AppError::Storage(format!("Failed to merge remote check-in: {e}")))?;
                }
            } else {
                let secondary_json =
                    serde_json::to_string(&rec.secondary_emotions).unwrap_or_else(|_| "[]".to_string());
                conn.execute(
                    "INSERT INTO check_in_records (
                        client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                        timestamp, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level, synced_at
                     ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14, ?15, ?16)",
                    params![
                        uuid_str,
                        rec.readiness_score as i64,
                        rec.emotion_detected.as_str(),
                        rec.processing_type.as_str(),
                        rec.duration_ms as i64,
                        rec.timestamp.to_rfc3339(),
                        rec.coach_response,
                        secondary_json,
                        rec.intensity.as_str(),
                        rec.confidence,
                        rec.confirmed_emotion.map(|e| e.as_str()),
                        i32::from(rec.is_confirmed),
                        i32::from(rec.was_corrected),
                        rec.user_notes,
                        rec.tone_level.as_str(),
                        now,
                    ],
                )
                .map_err(|e| AppError::Storage(format!("Failed to insert remote check-in: {e}")))?;
                merged = merged.saturating_add(1);
            }
        }
        Ok(merged)
    }

    pub fn unsynced_consents(&self) -> Result<Vec<(i64, SyncConsentEvent)>, AppError> {
        let conn = self.conn()?;
        let mut stmt = conn
            .prepare(
                "SELECT id, processing_preference, granted_at, version
                 FROM consent_records
                 WHERE sync_status != 'synced'
                 ORDER BY id ASC",
            )
            .map_err(|e| AppError::Storage(format!("Failed to query unsynced consents: {e}")))?;

        let rows = stmt
            .query_map([], |row| {
                let id: i64 = row.get(0)?;
                let pref_str: String = row.get(1)?;
                let granted_str: String = row.get(2)?;
                let version: i64 = row.get(3)?;
                let granted_at = DateTime::parse_from_rfc3339(&granted_str)
                    .map(|d| d.with_timezone(&Utc))
                    .unwrap_or_else(|_| Utc::now());
                let pref = if pref_str == "cloud" {
                    ProcessingPreference::Cloud
                } else {
                    ProcessingPreference::Edge
                };
                Ok((
                    id,
                    SyncConsentEvent {
                        processing_preference: pref,
                        granted_at,
                        version: version as u32,
                    },
                ))
            })
            .map_err(|e| AppError::Storage(format!("Failed to read unsynced consents: {e}")))?;

        let mut out = Vec::new();
        for row in rows {
            out.push(row.map_err(|e| AppError::Storage(format!("Consent decode failed: {e}")))?);
        }
        Ok(out)
    }

    pub fn mark_consents_synced(&self, ids: &[i64]) -> Result<(), AppError> {
        if ids.is_empty() {
            return Ok(());
        }
        let now = Utc::now().to_rfc3339();
        let conn = self.conn()?;
        for id in ids {
            conn.execute(
                "UPDATE consent_records SET sync_status = 'synced', synced_at = ?1 WHERE id = ?2",
                params![now, id],
            )
            .map_err(|e| AppError::Storage(format!("Failed to mark consent synced: {e}")))?;
        }
        Ok(())
    }

    pub fn local_preference_update(&self) -> Result<Option<SyncPreferenceUpdate>, AppError> {
        let consent = self.latest_consent()?;
        let research = self.get_flag("research_consent")?;
        if consent.is_none() && research.is_none() {
            return Ok(None);
        }
        let updated_at = self
            .get_flag("preferences_updated_at")?
            .and_then(|s| DateTime::parse_from_rfc3339(&s).ok())
            .map(|d| d.with_timezone(&Utc))
            .unwrap_or_else(Utc::now);

        Ok(Some(SyncPreferenceUpdate {
            processing_preference: consent.map(|c| c.processing_preference),
            research_opted_in: research.as_deref().map(|v| v == "opted_in"),
            updated_at,
        }))
    }

    /// Applies server-wins preferences when server timestamp is strictly newer (Story 7.6).
    pub fn apply_server_preferences(&self, pref: &SyncPreferenceUpdate) -> Result<(), AppError> {
        let local_ts = self
            .get_flag("preferences_updated_at")?
            .and_then(|s| DateTime::parse_from_rfc3339(&s).ok())
            .map(|d| d.with_timezone(&Utc));

        if let Some(local) = local_ts
            && local > pref.updated_at
        {
            return Ok(());
        }

        if let Some(proc_pref) = pref.processing_preference {
            let current = self.latest_consent()?.map(|c| c.processing_preference);
            if current != Some(proc_pref) {
                let conn = self.conn()?;
                conn.execute(
                    "INSERT INTO consent_records (processing_preference, granted_at, version, sync_status, synced_at)
                     VALUES (?1, ?2, 1, 'synced', ?2)",
                    params![proc_pref.as_str(), pref.updated_at.to_rfc3339()],
                )
                .map_err(|e| AppError::Storage(format!("Failed to apply server preference: {e}")))?;
            }
        }
        if let Some(opted_in) = pref.research_opted_in {
            let value = if opted_in { "opted_in" } else { "opted_out" };
            self.set_flag("research_consent", value)?;
        }
        self.set_flag("preferences_updated_at", &pref.updated_at.to_rfc3339())
    }

    pub fn pending_sync_count(&self) -> Result<u32, AppError> {
        let conn = self.conn()?;
        let check_ins: i64 = conn
            .query_row(
                "SELECT count(*) FROM check_in_records WHERE synced_at IS NULL",
                [],
                |r| r.get(0),
            )
            .map_err(|e| AppError::Storage(format!("Failed to count unsynced check-ins: {e}")))?;
        let consents: i64 = conn
            .query_row(
                "SELECT count(*) FROM consent_records WHERE sync_status != 'synced'",
                [],
                |r| r.get(0),
            )
            .map_err(|e| AppError::Storage(format!("Failed to count unsynced consents: {e}")))?;
        Ok((check_ins + consents).max(0) as u32)
    }

    pub fn record_sync_success(&self, synced_at: DateTime<Utc>) -> Result<(), AppError> {
        self.set_flag("last_synced_at", &synced_at.to_rfc3339())?;
        self.set_flag("last_sync_error", "")?;
        let conn = self.conn()?;
        conn.execute("DELETE FROM sync_queue", [])
            .map_err(|e| AppError::Storage(format!("Failed to flush sync queue: {e}")))?;
        Ok(())
    }

    pub fn record_sync_error(&self, err: &str) -> Result<(), AppError> {
        self.set_flag("last_sync_error", err)
    }

    pub fn last_synced_at(&self) -> Result<Option<DateTime<Utc>>, AppError> {
        Ok(self
            .get_flag("last_synced_at")?
            .and_then(|s| DateTime::parse_from_rfc3339(&s).ok())
            .map(|d| d.with_timezone(&Utc)))
    }

    pub fn last_sync_error(&self) -> Result<Option<String>, AppError> {
        Ok(self.get_flag("last_sync_error")?.filter(|s| !s.is_empty()))
    }

    /// Offline-first check-in history within the last `days` days (Stories 7.1 & 7.2 / NFR5 < 500ms).
    pub fn check_ins_within_days(&self, days: u32) -> Result<Vec<CheckInRecord>, AppError> {
        let cutoff = (Utc::now() - Duration::days(i64::from(days.max(1)))).to_rfc3339();
        let conn = self.conn()?;
        let mut stmt = conn
            .prepare(
                "SELECT id, client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                        timestamp, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 FROM check_in_records
                 WHERE timestamp >= ?1
                 ORDER BY timestamp DESC, id DESC
                 LIMIT 200",
            )
            .map_err(|e| AppError::Storage(format!("Failed to prepare history query: {e}")))?;

        let rows = stmt
            .query_map(params![cutoff], Self::decode_check_in_row)
            .map_err(|e| AppError::Storage(format!("Failed to fetch history check-ins: {e}")))?;

        let mut results = Vec::new();
        for row in rows {
            results.push(row.map_err(|e| AppError::Storage(format!("Row decode failed: {e}")))?);
        }
        Ok(results)
    }

    /// Computes instant local cached pattern insights from encrypted SQLCipher data (Story 7.3).
    pub fn cached_pattern_summary(
        &self,
        days: u32,
        is_online: bool,
    ) -> Result<CachedPatternSummary, AppError> {
        let period_days = days.clamp(1, 90);
        let records = self.check_ins_within_days(period_days)?;
        let count = records.len() as u32;

        if records.is_empty() {
            return Ok(CachedPatternSummary {
                period_days,
                check_in_count: 0,
                average_readiness: None,
                dominant_emotion: None,
                trend_direction: "insufficient_data".to_string(),
                note: if is_online {
                    "Complete a few check-ins to unlock personalized pattern insights.".to_string()
                } else {
                    "Offline local cache has no check-ins in this period yet.".to_string()
                },
                generated_at: Utc::now(),
            });
        }

        let avg = records.iter().map(|r| f64::from(r.readiness_score)).sum::<f64>()
            / records.len() as f64;
        let rounded_avg = (avg * 10.0).round() / 10.0;

        let mut counts: HashMap<Emotion, usize> = HashMap::new();
        for r in &records {
            let emo = r.confirmed_emotion.unwrap_or(r.emotion_detected);
            *counts.entry(emo).or_insert(0) += 1;
        }
        let dominant_emotion = counts
            .into_iter()
            .max_by_key(|(_, c)| *c)
            .map(|(emo, _)| emo);

        let trend_direction = if records.len() >= 4 {
            let mid = records.len() / 2;
            let recent_avg = records[..mid]
                .iter()
                .map(|r| f64::from(r.readiness_score))
                .sum::<f64>()
                / mid as f64;
            let earlier_avg = records[mid..]
                .iter()
                .map(|r| f64::from(r.readiness_score))
                .sum::<f64>()
                / (records.len() - mid) as f64;
            if recent_avg - earlier_avg >= 0.5 {
                "improving"
            } else if earlier_avg - recent_avg >= 0.5 {
                "dipping"
            } else {
                "steady"
            }
        } else {
            "steady"
        }
        .to_string();

        let note = if is_online {
            format!(
                "Computed from {count} encrypted local check-in(s) over the last {period_days} days."
            )
        } else {
            format!(
                "Showing offline cached insights from {count} local check-in(s). Cloud insights resume when online."
            )
        };

        Ok(CachedPatternSummary {
            period_days,
            check_in_count: count,
            average_readiness: Some(rounded_avg),
            dominant_emotion,
            trend_direction,
            note,
            generated_at: Utc::now(),
        })
    }

    /// Reads crisis hotlines from encrypted local cache (always available offline, Story 7.7).
    pub fn get_cached_hotlines(
        &self,
        country_code: Option<&str>,
    ) -> Result<Vec<CrisisHotline>, AppError> {
        let json_opt: Option<String> = {
            let conn = self.conn()?;
            conn.query_row(
                "SELECT payload_json FROM cached_hotlines WHERE id = 'primary'",
                [],
                |row| row.get(0),
            )
            .optional()
            .map_err(|e| AppError::Storage(format!("Failed to load cached hotlines: {e}")))?
        };

        let all: Vec<CrisisHotline> = json_opt
            .as_deref()
            .and_then(|j| serde_json::from_str(j).ok())
            .filter(|v: &Vec<CrisisHotline>| !v.is_empty())
            .unwrap_or_else(|| crisis_hotlines(None));

        let Some(code) = country_code else {
            return Ok(all);
        };
        let upper = code.trim().to_uppercase();
        if upper.is_empty() || upper == "ALL" {
            return Ok(all);
        }
        let filtered: Vec<CrisisHotline> = all
            .iter()
            .filter(|h| h.country == upper || h.country == "INTL")
            .cloned()
            .collect();
        if filtered.is_empty() {
            Ok(all)
        } else {
            Ok(filtered)
        }
    }

    /// Refreshes cached crisis hotlines when online (Story 7.7).
    pub fn update_cached_hotlines(&self, hotlines: &[CrisisHotline]) -> Result<(), AppError> {
        if hotlines.is_empty() {
            return Ok(());
        }
        let json = serde_json::to_string(hotlines)
            .map_err(|e| AppError::Storage(format!("Failed to serialize hotlines: {e}")))?;
        let conn = self.conn()?;
        conn.execute(
            "INSERT INTO cached_hotlines (id, payload_json, updated_at) VALUES ('primary', ?1, ?2)
             ON CONFLICT(id) DO UPDATE SET payload_json = excluded.payload_json, updated_at = excluded.updated_at",
            params![json, Utc::now().to_rfc3339()],
        )
        .map_err(|e| AppError::Storage(format!("Failed to cache hotlines: {e}")))?;
        Ok(())
    }

    // --- Phase 4: Tone Preferences (3.9), Crisis Audit (4.5/4.8/5.7), Data Ownership (5.1-5.5) ---

    pub fn set_tone_preference(&self, pref: TonePreference) -> Result<(), AppError> {
        self.set_flag("tone_preference", pref.as_str())
    }

    pub fn get_tone_preference(&self) -> Result<TonePreference, AppError> {
        Ok(self
            .get_flag("tone_preference")?
            .as_deref()
            .and_then(TonePreference::from_str_opt)
            .unwrap_or(TonePreference::Auto))
    }

    /// Appends a crisis safety event and enforces 90-day audit retention (Story 5.7).
    pub fn record_crisis_audit(
        &self,
        event_type: &str,
        severity: CrisisSeverity,
        details: &str,
    ) -> Result<CrisisAuditEntry, AppError> {
        let now = Utc::now();
        let cutoff = (now - Duration::days(90)).to_rfc3339();
        let conn = self.conn()?;
        let _ = conn.execute(
            "DELETE FROM crisis_audit_logs WHERE timestamp < ?1",
            params![cutoff],
        );
        conn.execute(
            "INSERT INTO crisis_audit_logs (event_type, severity, details, timestamp)
             VALUES (?1, ?2, ?3, ?4)",
            params![event_type, severity.as_str(), details, now.to_rfc3339()],
        )
        .map_err(|e| AppError::Storage(format!("Failed to record crisis audit: {e}")))?;
        let id = conn.last_insert_rowid();
        Ok(CrisisAuditEntry {
            id,
            event_type: event_type.to_string(),
            severity,
            details: details.to_string(),
            timestamp: now,
        })
    }

    pub fn get_crisis_audit_logs(&self, days: u32) -> Result<Vec<CrisisAuditEntry>, AppError> {
        let cutoff = (Utc::now() - Duration::days(i64::from(days.clamp(1, 90)))).to_rfc3339();
        let conn = self.conn()?;
        let mut stmt = conn
            .prepare(
                "SELECT id, event_type, severity, details, timestamp
                 FROM crisis_audit_logs
                 WHERE timestamp >= ?1
                 ORDER BY id DESC
                 LIMIT 100",
            )
            .map_err(|e| AppError::Storage(format!("Failed to prepare crisis audit query: {e}")))?;

        let rows = stmt
            .query_map(params![cutoff], |row| {
                let sev_str: String = row.get(2)?;
                let ts_str: String = row.get(4)?;
                let severity = match sev_str.as_str() {
                    "critical" => CrisisSeverity::Critical,
                    "high" => CrisisSeverity::High,
                    "elevated" => CrisisSeverity::Elevated,
                    _ => CrisisSeverity::None,
                };
                let timestamp = DateTime::parse_from_rfc3339(&ts_str)
                    .map(|d| d.with_timezone(&Utc))
                    .unwrap_or_else(|_| Utc::now());
                Ok(CrisisAuditEntry {
                    id: row.get(0)?,
                    event_type: row.get(1)?,
                    severity,
                    details: row.get(3)?,
                    timestamp,
                })
            })
            .map_err(|e| AppError::Storage(format!("Failed to query crisis audit logs: {e}")))?;

        let mut out = Vec::new();
        for row in rows {
            out.push(row.map_err(|e| AppError::Storage(format!("Audit decode failed: {e}")))?);
        }
        Ok(out)
    }

    /// Story 4.8: Returns true when a high/critical crisis event occurred in the last 72h
    /// and has not yet been followed up with a gentle post-crisis check-in.
    pub fn has_pending_post_crisis_followup(&self) -> Result<bool, AppError> {
        let logs = self.get_crisis_audit_logs(3)?;
        for entry in logs {
            if entry.event_type == "post_crisis_followup_completed" {
                return Ok(false);
            }
            if matches!(entry.severity, CrisisSeverity::High | CrisisSeverity::Critical) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    pub fn complete_post_crisis_followup(&self, note: &str) -> Result<CrisisAuditEntry, AppError> {
        self.record_crisis_audit("post_crisis_followup_completed", CrisisSeverity::None, note)
    }

    /// Story 5.1: Data Ownership Dashboard aggregate summary.
    pub fn data_ownership_summary(
        &self,
        tc_key: &[u8; 32],
    ) -> Result<DataOwnershipSummary, AppError> {
        let (total_check_ins, total_consents, crisis_audit_count, oldest, newest) = {
            let conn = self.conn()?;
            let ci: i64 = conn
                .query_row("SELECT count(*) FROM check_in_records", [], |r| r.get(0))
                .map_err(|e| AppError::Storage(format!("Count check-ins failed: {e}")))?;
            let cons: i64 = conn
                .query_row("SELECT count(*) FROM consent_records", [], |r| r.get(0))
                .map_err(|e| AppError::Storage(format!("Count consents failed: {e}")))?;
            let audits: i64 = conn
                .query_row("SELECT count(*) FROM crisis_audit_logs", [], |r| r.get(0))
                .map_err(|e| AppError::Storage(format!("Count crisis audits failed: {e}")))?;
            let oldest: Option<String> = conn
                .query_row("SELECT min(timestamp) FROM check_in_records", [], |r| r.get(0))
                .optional()
                .ok()
                .flatten();
            let newest: Option<String> = conn
                .query_row("SELECT max(timestamp) FROM check_in_records", [], |r| r.get(0))
                .optional()
                .ok()
                .flatten();
            (ci, cons, audits, oldest, newest)
        };

        let parse_ts = |s: Option<String>| {
            s.and_then(|v| DateTime::parse_from_rfc3339(&v).ok())
                .map(|d| d.with_timezone(&Utc))
        };

        let contacts_count = self.get_trusted_contacts(tc_key).map(|c| c.len()).unwrap_or(0) as u32;
        let consent = self.latest_consent()?;
        let research_opted_in = self.get_flag("research_consent")?.as_deref() == Some("opted_in");
        let tone_preference = self.get_tone_preference()?;
        let cloud_synced_email = self.load_cloud_session()?.map(|s| s.email);

        Ok(DataOwnershipSummary {
            total_check_ins: total_check_ins.max(0) as u32,
            total_consents: total_consents.max(0) as u32,
            trusted_contacts_count: contacts_count,
            crisis_audit_count: crisis_audit_count.max(0) as u32,
            processing_preference: consent.map(|c| c.processing_preference),
            research_opted_in,
            tone_preference,
            sqlcipher_encrypted: true,
            trusted_circle_separate_key: true,
            cloud_synced_email,
            oldest_check_in: parse_ts(oldest),
            newest_check_in: parse_ts(newest),
        })
    }

    /// Story 5.2: Generates a portable CSV, JSON, or printable Markdown wellness report
    /// (excluding raw voice audio which is never stored, NFR10).
    pub fn export_user_data(&self, format: &str) -> Result<DataExportBundle, AppError> {
        let now = Utc::now();
        let date_tag = now.format("%Y-%m-%d").to_string();
        let check_ins = self.recent_check_ins(1000)?;
        let consent = self.latest_consent()?;
        let audits = self.get_crisis_audit_logs(90)?;

        match format.trim().to_lowercase().as_str() {
            "csv" => {
                let mut csv = String::from(
                    "timestamp,readiness_score,emotion_detected,confirmed_emotion,intensity,confidence,processing_type,tone_level,notes\n",
                );
                for c in &check_ins {
                    let notes = c
                        .user_notes
                        .as_deref()
                        .unwrap_or("")
                        .replace('"', "\"\"");
                    let confirmed = c.confirmed_emotion.map_or("", |e| e.as_str());
                    csv.push_str(&format!(
                        "{},{},{},{},{},{:.2},{},{},\"{}\"\n",
                        c.timestamp.to_rfc3339(),
                        c.readiness_score,
                        c.emotion_detected.as_str(),
                        confirmed,
                        c.intensity.as_str(),
                        c.confidence,
                        c.processing_type.as_str(),
                        c.tone_level.as_str(),
                        notes
                    ));
                }
                Ok(DataExportBundle {
                    format: "csv".to_string(),
                    filename: format!("moodvoice-export-{date_tag}.csv"),
                    content: csv,
                    exported_at: now,
                })
            }
            "report" | "markdown" => {
                let report = crate::patterns::analyze_pattern_intelligence(&check_ins, 30);
                let mut md = format!(
                    "# MoodVoice Wellness Summary ({date_tag})\n\n\
                     - **Check-Ins Exported:** {}\n\
                     - **Average Readiness (30d):** {}\n\
                     - **Processing Mode:** {}\n\
                     - **Narrative:** {}\n\n\
                     ## Recent Check-Ins\n",
                    check_ins.len(),
                    report
                        .average_readiness
                        .map_or_else(|| "N/A".to_string(), |v| format!("{v}/10")),
                    consent
                        .as_ref()
                        .map_or("edge", |c| c.processing_preference.as_str()),
                    report.monthly_narrative,
                );
                for c in check_ins.iter().take(30) {
                    md.push_str(&format!(
                        "- **{}** — Score {}/10 · {} ({})\n",
                        c.timestamp.format("%Y-%m-%d %H:%M UTC"),
                        c.readiness_score,
                        c.confirmed_emotion.unwrap_or(c.emotion_detected).as_str(),
                        c.processing_type.as_str()
                    ));
                }
                Ok(DataExportBundle {
                    format: "report".to_string(),
                    filename: format!("moodvoice-wellness-report-{date_tag}.md"),
                    content: md,
                    exported_at: now,
                })
            }
            _ => {
                let bundle = serde_json::json!({
                    "exportedAt": now.to_rfc3339(),
                    "privacyNotice": "Raw voice recordings are never stored (NFR10).",
                    "latestConsent": consent,
                    "checkIns": check_ins,
                    "crisisAuditLogs90d": audits,
                });
                let content = serde_json::to_string_pretty(&bundle)
                    .map_err(|e| AppError::Storage(format!("JSON export failed: {e}")))?;
                Ok(DataExportBundle {
                    format: "json".to_string(),
                    filename: format!("moodvoice-export-{date_tag}.json"),
                    content,
                    exported_at: now,
                })
            }
        }
    }

    // --- Phase 5: Epic 6 Notification Settings & Quiet Hours Daily Cap (Stories 6.1–6.6) ---

    pub fn get_notification_settings(&self) -> Result<NotificationSettings, AppError> {
        let Some(raw) = self.get_flag("notification_settings")? else {
            return Ok(NotificationSettings::default());
        };
        serde_json::from_str(&raw).map_err(|e| {
            AppError::Storage(format!("Failed to decode notification settings: {e}"))
        })
    }

    pub fn save_notification_settings(
        &self,
        settings: &NotificationSettings,
    ) -> Result<NotificationSettings, AppError> {
        let mut updated = settings.clone();
        updated.updated_at = Utc::now();
        let json = serde_json::to_string(&updated).map_err(|e| {
            AppError::Storage(format!("Failed to serialize notification settings: {e}"))
        })?;
        self.set_flag("notification_settings", &json)?;
        self.set_flag("preferences_updated_at", &updated.updated_at.to_rfc3339())?;
        Ok(updated)
    }

    pub fn record_notification_sent(
        &self,
        category: NotificationCategory,
    ) -> Result<(), AppError> {
        let now = Utc::now();
        let stale_cutoff = (now - Duration::hours(24)).to_rfc3339();
        let conn = self.conn()?;
        // Story 6.5: discard stale notification entries > 24h old
        let _ = conn.execute(
            "DELETE FROM notification_history WHERE sent_at < ?1",
            params![stale_cutoff],
        );
        conn.execute(
            "INSERT INTO notification_history (category, is_crisis, sent_at) VALUES (?1, ?2, ?3)",
            params![
                category.as_str(),
                i32::from(category.is_crisis()),
                now.to_rfc3339()
            ],
        )
        .map_err(|e| AppError::Storage(format!("Failed to record notification: {e}")))?;
        Ok(())
    }

    pub fn non_crisis_notifications_sent_today(&self) -> Result<u32, AppError> {
        let cutoff = (Utc::now() - Duration::hours(24)).to_rfc3339();
        let conn = self.conn()?;
        let count: i64 = conn
            .query_row(
                "SELECT count(*) FROM notification_history WHERE is_crisis = 0 AND sent_at >= ?1",
                params![cutoff],
                |r| r.get(0),
            )
            .map_err(|e| AppError::Storage(format!("Failed to count notifications: {e}")))?;
        Ok(count.max(0) as u32)
    }

    /// Story 5.3: Permanently wipes all user data from the encrypted SQLCipher vault
    /// while preserving offline crisis hotlines cache for immediate safety (Story 7.7).
    pub fn delete_all_local_data(&self) -> Result<(), AppError> {
        let conn = self.conn()?;
        conn.execute_batch(
            "DELETE FROM check_in_records;
             DELETE FROM consent_records;
             DELETE FROM trusted_circle_blobs;
             DELETE FROM crisis_audit_logs;
             DELETE FROM notification_history;
             DELETE FROM sync_queue;
             DELETE FROM cloud_sessions;
             DELETE FROM app_flags;
             DELETE FROM user_profiles;
             VACUUM;",
        )
        .map_err(|e| AppError::Storage(format!("Full local wipe failed: {e}")))?;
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
        let tone_pref = self.get_tone_preference()?;
        let followup_due = self.has_pending_post_crisis_followup().unwrap_or(false);
        let crisis = assess_crisis_state(&recent, &[], tone_pref, followup_due);
        let active_tone = crisis.recommended_tone;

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

    #[test]
    fn offline_history_cached_patterns_and_append_only_sync_merge() {
        let store = EncryptedStore::open_in_memory("sync-test-key").expect("mem db");
        store
            .save_consent(ProcessingPreference::Edge)
            .expect("consent");

        let mut all = BTreeMap::new();
        all.insert("calm".to_string(), 0.8);
        let det_calm = EmotionDetectionResult {
            primary_emotion: Emotion::Calm,
            confidence: 0.8,
            all_emotions: all.clone(),
        };
        let local = build_check_in_record(&det_calm, ProcessingPreference::Edge, 1400);
        store.insert_check_in(&local).expect("insert local");

        assert_eq!(store.unsynced_check_ins().expect("unsynced").len(), 1);
        assert!(store.pending_sync_count().expect("pending") >= 2); // 1 check-in + 1 consent

        // Append-only remote merge ignores duplicates and adds records from other devices
        let remote = build_check_in_record(&det_calm, ProcessingPreference::Cloud, 1500);
        let added = store
            .upsert_remote_check_ins(&[local.clone(), remote.clone()])
            .expect("merge remote");
        assert_eq!(added, 1);
        assert_eq!(store.check_ins_within_days(7).expect("7d history").len(), 2);

        // Cached offline pattern insights compute instantaneously from SQLCipher
        let summary = store.cached_pattern_summary(7, false).expect("pattern summary");
        assert_eq!(summary.check_in_count, 2);
        assert_eq!(summary.dominant_emotion, Some(Emotion::Calm));
        assert!(summary.note.contains("offline cached"));

        // Offline hotlines are pre-seeded automatically (Story 7.7)
        let fr_hotlines = store.get_cached_hotlines(Some("FR")).expect("fr hotlines");
        assert!(fr_hotlines.iter().any(|h| h.number == "3114"));

        // Server-wins preferences apply when server timestamp is newer
        let newer = SyncPreferenceUpdate {
            processing_preference: Some(ProcessingPreference::Cloud),
            research_opted_in: Some(true),
            updated_at: Utc::now() + Duration::minutes(1),
        };
        store
            .apply_server_preferences(&newer)
            .expect("apply server prefs");
        assert_eq!(
            store.latest_consent().expect("consent").map(|c| c.processing_preference),
            Some(ProcessingPreference::Cloud)
        );
        assert_eq!(
            store.get_flag("research_consent").expect("research").as_deref(),
            Some("opted_in")
        );
    }

    #[test]
    fn data_ownership_export_crisis_audit_and_full_wipe() {
        let store = EncryptedStore::open_in_memory("privacy-test-key").expect("mem db");
        let tc_key = [0x42u8; 32];

        store.setup_pin_auth("123456").expect("pin");
        store.save_consent(ProcessingPreference::Edge).expect("consent");
        store.save_research_consent(true).expect("research");
        store.set_tone_preference(TonePreference::Neutral).expect("tone pref");
        crate::perform_edge_check_in(&store, None, 16_000, 1200).expect("check-in");

        // Record high-severity crisis audit -> triggers pending post-crisis follow-up (Story 4.8)
        store
            .record_crisis_audit("im_okay_escalated", CrisisSeverity::High, "User requested help")
            .expect("audit");
        assert!(store.has_pending_post_crisis_followup().expect("followup due"));
        store
            .complete_post_crisis_followup("Feeling steadier today")
            .expect("complete followup");
        assert!(!store.has_pending_post_crisis_followup().expect("followup cleared"));

        // Data ownership summary (Story 5.1)
        let summary = store.data_ownership_summary(&tc_key).expect("summary");
        assert_eq!(summary.total_check_ins, 1);
        assert_eq!(summary.crisis_audit_count, 2);
        assert_eq!(summary.tone_preference, TonePreference::Neutral);
        assert!(summary.research_opted_in);

        // Exports: CSV, JSON, and Markdown Report (Story 5.2)
        let csv = store.export_user_data("csv").expect("csv");
        assert!(csv.filename.ends_with(".csv"));
        assert!(csv.content.contains("readiness_score"));
        let json = store.export_user_data("json").expect("json");
        assert!(json.content.contains("crisisAuditLogs90d"));
        let report = store.export_user_data("report").expect("report");
        assert!(report.content.contains("# MoodVoice Wellness Summary"));

        // Full local wipe (Story 5.3) preserves offline hotlines cache (Story 7.7)
        store.delete_all_local_data().expect("full wipe");
        let after = store.data_ownership_summary(&tc_key).expect("after wipe");
        assert_eq!(after.total_check_ins, 0);
        assert_eq!(after.crisis_audit_count, 0);
        assert!(!store.bootstrap_state(false).expect("boot").has_profile);
        assert!(!store.get_cached_hotlines(Some("FR")).expect("hotlines").is_empty());
    }
}
