use std::collections::HashMap;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use mv_shared::{
    AppError, CheckInRecord, Emotion, EmotionalIntensity, ProcessingPreference,
    PushTokenRegistration, SyncConsentEvent, SyncPreferenceUpdate, ToneLevel,
};
use sqlx::{PgPool, Row};
use tokio::sync::RwLock;
use uuid::Uuid;

#[derive(Debug, Clone)]
pub struct CloudUser {
    pub id: Uuid,
    pub email: String,
    pub password_hash: String,
}

#[derive(Debug, Clone)]
pub struct RefreshTokenRecord {
    pub user_id: Uuid,
    pub device_name: String,
    pub expires_at: DateTime<Utc>,
    pub revoked: bool,
}

#[async_trait]
pub trait ApiRepository: Send + Sync {
    fn backend_name(&self) -> &'static str;

    async fn create_user(
        &self,
        id: Uuid,
        email: &str,
        password_hash: &str,
    ) -> Result<CloudUser, AppError>;

    async fn find_user_by_email(&self, email: &str) -> Result<Option<CloudUser>, AppError>;

    async fn find_user_by_id(&self, id: Uuid) -> Result<Option<CloudUser>, AppError>;

    async fn save_refresh_token(
        &self,
        token_hash: &str,
        user_id: Uuid,
        device_name: &str,
        expires_at: DateTime<Utc>,
    ) -> Result<(), AppError>;

    /// Atomically marks a refresh token revoked (single-use rotation) and returns its record.
    async fn consume_refresh_token(
        &self,
        token_hash: &str,
    ) -> Result<Option<RefreshTokenRecord>, AppError>;

    async fn revoke_refresh_token(&self, token_hash: &str) -> Result<(), AppError>;

    async fn record_consents(
        &self,
        user_id: Uuid,
        device_id: &str,
        consents: &[SyncConsentEvent],
    ) -> Result<Option<SyncConsentEvent>, AppError>;

    async fn latest_consent(&self, user_id: Uuid) -> Result<Option<SyncConsentEvent>, AppError>;

    /// Append-only merge keyed by `client_uuid` (Story 7.6: zero check-in loss across devices).
    async fn upsert_check_ins(
        &self,
        user_id: Uuid,
        check_ins: &[CheckInRecord],
    ) -> Result<u32, AppError>;

    async fn list_check_ins(
        &self,
        user_id: Uuid,
        since: Option<DateTime<Utc>>,
    ) -> Result<Vec<CheckInRecord>, AppError>;

    /// Server-wins preference merge keyed by latest `updated_at` timestamp (Story 7.6).
    async fn merge_preferences(
        &self,
        user_id: Uuid,
        incoming: Option<&SyncPreferenceUpdate>,
    ) -> Result<Option<SyncPreferenceUpdate>, AppError>;

    /// Permanently deletes the cloud user and cascades all associated records (Story 5.3).
    async fn delete_user(&self, user_id: Uuid) -> Result<bool, AppError>;

    /// Registers/updates an APNs/FCM push token for a device (Stories 6.2 & 6.6 / NFR37).
    async fn save_push_token(
        &self,
        user_id: Uuid,
        registration: &PushTokenRegistration,
    ) -> Result<(), AppError>;

    /// Lists all registered push tokens for a user so APNs/FCM notifications can be dispatched.
    async fn list_push_tokens(&self, user_id: Uuid) -> Result<Vec<PushTokenRegistration>, AppError>;
}

// ---------------------------------------------------------------------------
// PostgreSQL (SQLx) implementation
// ---------------------------------------------------------------------------

pub struct PgRepository {
    pool: PgPool,
}

impl PgRepository {
    pub async fn connect_and_migrate(database_url: &str) -> Result<Self, AppError> {
        let pool = PgPool::connect(database_url)
            .await
            .map_err(|e| AppError::Storage(format!("PostgreSQL connect failed: {e}")))?;
        sqlx::migrate!("./migrations")
            .run(&pool)
            .await
            .map_err(|e| AppError::Storage(format!("PostgreSQL migration failed: {e}")))?;
        Ok(Self { pool })
    }
}

#[async_trait]
impl ApiRepository for PgRepository {
    fn backend_name(&self) -> &'static str {
        "postgresql"
    }

    async fn create_user(
        &self,
        id: Uuid,
        email: &str,
        password_hash: &str,
    ) -> Result<CloudUser, AppError> {
        sqlx::query(
            "INSERT INTO cloud_users (id, email, password_hash) VALUES ($1, $2, $3)",
        )
        .bind(id)
        .bind(email)
        .bind(password_hash)
        .execute(&self.pool)
        .await
        .map_err(|e| {
            let msg = e.to_string();
            if msg.contains("duplicate key") || msg.contains("unique") {
                AppError::Validation("An account with this email already exists".to_string())
            } else {
                AppError::Storage(format!("Failed to create cloud user: {e}"))
            }
        })?;

        Ok(CloudUser {
            id,
            email: email.to_string(),
            password_hash: password_hash.to_string(),
        })
    }

    async fn find_user_by_email(&self, email: &str) -> Result<Option<CloudUser>, AppError> {
        let row = sqlx::query(
            "SELECT id, email, password_hash FROM cloud_users WHERE email = $1",
        )
        .bind(email)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to fetch user by email: {e}")))?;

        Ok(row.map(|r| CloudUser {
            id: r.get("id"),
            email: r.get("email"),
            password_hash: r.get("password_hash"),
        }))
    }

    async fn find_user_by_id(&self, id: Uuid) -> Result<Option<CloudUser>, AppError> {
        let row = sqlx::query(
            "SELECT id, email, password_hash FROM cloud_users WHERE id = $1",
        )
        .bind(id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to fetch user by id: {e}")))?;

        Ok(row.map(|r| CloudUser {
            id: r.get("id"),
            email: r.get("email"),
            password_hash: r.get("password_hash"),
        }))
    }

    async fn save_refresh_token(
        &self,
        token_hash: &str,
        user_id: Uuid,
        device_name: &str,
        expires_at: DateTime<Utc>,
    ) -> Result<(), AppError> {
        sqlx::query(
            "INSERT INTO refresh_tokens (token_hash, user_id, device_name, expires_at, revoked)
             VALUES ($1, $2, $3, $4, FALSE)",
        )
        .bind(token_hash)
        .bind(user_id)
        .bind(device_name)
        .bind(expires_at)
        .execute(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to store refresh token: {e}")))?;
        Ok(())
    }

    async fn consume_refresh_token(
        &self,
        token_hash: &str,
    ) -> Result<Option<RefreshTokenRecord>, AppError> {
        let row = sqlx::query(
            "UPDATE refresh_tokens
             SET revoked = TRUE
             WHERE token_hash = $1 AND revoked = FALSE
             RETURNING user_id, device_name, expires_at, revoked",
        )
        .bind(token_hash)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to consume refresh token: {e}")))?;

        Ok(row.map(|r| RefreshTokenRecord {
            user_id: r.get("user_id"),
            device_name: r.get("device_name"),
            expires_at: r.get("expires_at"),
            revoked: r.get("revoked"),
        }))
    }

    async fn revoke_refresh_token(&self, token_hash: &str) -> Result<(), AppError> {
        sqlx::query("UPDATE refresh_tokens SET revoked = TRUE WHERE token_hash = $1")
            .bind(token_hash)
            .execute(&self.pool)
            .await
            .map_err(|e| AppError::Storage(format!("Failed to revoke refresh token: {e}")))?;
        Ok(())
    }

    async fn record_consents(
        &self,
        user_id: Uuid,
        device_id: &str,
        consents: &[SyncConsentEvent],
    ) -> Result<Option<SyncConsentEvent>, AppError> {
        for c in consents {
            sqlx::query(
                "INSERT INTO consent_audit_log (user_id, processing_preference, granted_at, version, device_id)
                 VALUES ($1, $2, $3, $4, $5)",
            )
            .bind(user_id)
            .bind(c.processing_preference.as_str())
            .bind(c.granted_at)
            .bind(c.version as i32)
            .bind(device_id)
            .execute(&self.pool)
            .await
            .map_err(|e| AppError::Storage(format!("Failed to append consent audit: {e}")))?;
        }
        self.latest_consent(user_id).await
    }

    async fn latest_consent(&self, user_id: Uuid) -> Result<Option<SyncConsentEvent>, AppError> {
        let row = sqlx::query(
            "SELECT processing_preference, granted_at, version
             FROM consent_audit_log
             WHERE user_id = $1
             ORDER BY granted_at DESC, id DESC
             LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to fetch latest consent: {e}")))?;

        Ok(row.map(|r| {
            let pref: String = r.get("processing_preference");
            SyncConsentEvent {
                processing_preference: if pref == "cloud" {
                    ProcessingPreference::Cloud
                } else {
                    ProcessingPreference::Edge
                },
                granted_at: r.get("granted_at"),
                version: r.get::<i32, _>("version") as u32,
            }
        }))
    }

    async fn upsert_check_ins(
        &self,
        user_id: Uuid,
        check_ins: &[CheckInRecord],
    ) -> Result<u32, AppError> {
        let mut accepted = 0u32;
        for c in check_ins {
            let sec_json = serde_json::to_value(&c.secondary_emotions).unwrap_or_default();
            sqlx::query(
                "INSERT INTO cloud_check_ins (
                    client_uuid, user_id, readiness_score, emotion_detected, processing_type,
                    duration_ms, recorded_at, coach_response, secondary_emotions, intensity,
                    confidence, confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16)
                 ON CONFLICT (client_uuid) DO UPDATE SET
                    confirmed_emotion = COALESCE(EXCLUDED.confirmed_emotion, cloud_check_ins.confirmed_emotion),
                    is_confirmed = cloud_check_ins.is_confirmed OR EXCLUDED.is_confirmed,
                    was_corrected = cloud_check_ins.was_corrected OR EXCLUDED.was_corrected,
                    user_notes = COALESCE(EXCLUDED.user_notes, cloud_check_ins.user_notes)",
            )
            .bind(c.client_uuid)
            .bind(user_id)
            .bind(c.readiness_score as i16)
            .bind(c.emotion_detected.as_str())
            .bind(c.processing_type.as_str())
            .bind(c.duration_ms as i32)
            .bind(c.timestamp)
            .bind(&c.coach_response)
            .bind(sec_json)
            .bind(c.intensity.as_str())
            .bind(c.confidence)
            .bind(c.confirmed_emotion.map(|e| e.as_str()))
            .bind(c.is_confirmed)
            .bind(c.was_corrected)
            .bind(&c.user_notes)
            .bind(c.tone_level.as_str())
            .execute(&self.pool)
            .await
            .map_err(|e| AppError::Storage(format!("Failed to upsert cloud check-in: {e}")))?;
            accepted = accepted.saturating_add(1);
        }
        Ok(accepted)
    }

    async fn list_check_ins(
        &self,
        user_id: Uuid,
        since: Option<DateTime<Utc>>,
    ) -> Result<Vec<CheckInRecord>, AppError> {
        let rows = if let Some(since_ts) = since {
            sqlx::query(
                "SELECT client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                        recorded_at, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 FROM cloud_check_ins
                 WHERE user_id = $1 AND synced_at >= $2
                 ORDER BY recorded_at DESC
                 LIMIT 200",
            )
            .bind(user_id)
            .bind(since_ts)
            .fetch_all(&self.pool)
            .await
        } else {
            sqlx::query(
                "SELECT client_uuid, readiness_score, emotion_detected, processing_type, duration_ms,
                        recorded_at, coach_response, secondary_emotions, intensity, confidence,
                        confirmed_emotion, is_confirmed, was_corrected, user_notes, tone_level
                 FROM cloud_check_ins
                 WHERE user_id = $1
                 ORDER BY recorded_at DESC
                 LIMIT 200",
            )
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
        }
        .map_err(|e| AppError::Storage(format!("Failed to query cloud check-ins: {e}")))?;

        let mut out = Vec::with_capacity(rows.len());
        for (idx, r) in rows.into_iter().enumerate() {
            let emotion_str: String = r.get("emotion_detected");
            let proc_str: String = r.get("processing_type");
            let sec_val: serde_json::Value = r.get("secondary_emotions");
            let intensity_str: String = r.get("intensity");
            let confirmed_str: Option<String> = r.get("confirmed_emotion");
            let tone_str: String = r.get("tone_level");

            out.push(CheckInRecord {
                id: (idx + 1) as i64,
                client_uuid: r.get("client_uuid"),
                readiness_score: r.get::<i16, _>("readiness_score") as u8,
                emotion_detected: Emotion::from_label(&emotion_str).unwrap_or(Emotion::Mixed),
                processing_type: if proc_str == "cloud" {
                    ProcessingPreference::Cloud
                } else {
                    ProcessingPreference::Edge
                },
                duration_ms: r.get::<i32, _>("duration_ms") as u32,
                timestamp: r.get("recorded_at"),
                coach_response: r.get("coach_response"),
                secondary_emotions: serde_json::from_value(sec_val).unwrap_or_default(),
                intensity: match intensity_str.as_str() {
                    "strong" => EmotionalIntensity::Strong,
                    "mild" => EmotionalIntensity::Mild,
                    _ => EmotionalIntensity::Moderate,
                },
                confidence: r.get("confidence"),
                confirmed_emotion: confirmed_str.as_deref().and_then(Emotion::from_label),
                is_confirmed: r.get("is_confirmed"),
                was_corrected: r.get("was_corrected"),
                user_notes: r.get("user_notes"),
                tone_level: match tone_str.as_str() {
                    "neutral" => ToneLevel::Neutral,
                    "clinical" => ToneLevel::Clinical,
                    _ => ToneLevel::Standard,
                },
            });
        }
        Ok(out)
    }

    async fn merge_preferences(
        &self,
        user_id: Uuid,
        incoming: Option<&SyncPreferenceUpdate>,
    ) -> Result<Option<SyncPreferenceUpdate>, AppError> {
        let existing_row = sqlx::query(
            "SELECT processing_preference, research_opted_in, updated_at
             FROM user_preferences WHERE user_id = $1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to load preferences: {e}")))?;

        let existing = existing_row.map(|r| {
            let pref: Option<String> = r.get("processing_preference");
            SyncPreferenceUpdate {
                processing_preference: pref.as_deref().map(|s| {
                    if s == "cloud" {
                        ProcessingPreference::Cloud
                    } else {
                        ProcessingPreference::Edge
                    }
                }),
                research_opted_in: r.get("research_opted_in"),
                updated_at: r.get("updated_at"),
            }
        });

        let Some(inc) = incoming else {
            return Ok(existing);
        };

        if let Some(ref cur) = existing
            && cur.updated_at >= inc.updated_at
        {
            // Server-wins when server timestamp is newer or equal (Story 7.6)
            return Ok(Some(cur.clone()));
        }

        let merged = SyncPreferenceUpdate {
            processing_preference: inc
                .processing_preference
                .or_else(|| existing.as_ref().and_then(|e| e.processing_preference)),
            research_opted_in: inc
                .research_opted_in
                .or_else(|| existing.as_ref().and_then(|e| e.research_opted_in)),
            updated_at: inc.updated_at,
        };

        sqlx::query(
            "INSERT INTO user_preferences (user_id, processing_preference, research_opted_in, updated_at)
             VALUES ($1, $2, $3, $4)
             ON CONFLICT (user_id) DO UPDATE SET
                processing_preference = EXCLUDED.processing_preference,
                research_opted_in = EXCLUDED.research_opted_in,
                updated_at = EXCLUDED.updated_at",
        )
        .bind(user_id)
        .bind(merged.processing_preference.map(|p| p.as_str()))
        .bind(merged.research_opted_in)
        .bind(merged.updated_at)
        .execute(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to save preferences: {e}")))?;

        Ok(Some(merged))
    }

    async fn delete_user(&self, user_id: Uuid) -> Result<bool, AppError> {
        // ON DELETE CASCADE cleans refresh_tokens, consent_audit_log, cloud_check_ins, user_preferences, device_push_tokens
        let result = sqlx::query("DELETE FROM cloud_users WHERE id = $1")
            .bind(user_id)
            .execute(&self.pool)
            .await
            .map_err(|e| AppError::Storage(format!("Failed to delete cloud user: {e}")))?;
        Ok(result.rows_affected() > 0)
    }

    async fn save_push_token(
        &self,
        user_id: Uuid,
        registration: &PushTokenRegistration,
    ) -> Result<(), AppError> {
        sqlx::query(
            "INSERT INTO device_push_tokens (user_id, device_id, platform, token, critical_alerts_granted, updated_at)
             VALUES ($1, $2, $3, $4, $5, NOW())
             ON CONFLICT (user_id, device_id) DO UPDATE SET
                platform = EXCLUDED.platform,
                token = EXCLUDED.token,
                critical_alerts_granted = EXCLUDED.critical_alerts_granted,
                updated_at = NOW()",
        )
        .bind(user_id)
        .bind(&registration.device_id)
        .bind(&registration.platform)
        .bind(&registration.token)
        .bind(registration.critical_alerts_granted)
        .execute(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to store push token: {e}")))?;
        Ok(())
    }

    async fn list_push_tokens(&self, user_id: Uuid) -> Result<Vec<PushTokenRegistration>, AppError> {
        let rows = sqlx::query(
            "SELECT device_id, platform, token, critical_alerts_granted
             FROM device_push_tokens
             WHERE user_id = $1
             ORDER BY updated_at DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|e| AppError::Storage(format!("Failed to list push tokens: {e}")))?;

        Ok(rows
            .into_iter()
            .map(|r| PushTokenRegistration {
                platform: r.get("platform"),
                device_id: r.get("device_id"),
                token: r.get("token"),
                critical_alerts_granted: r.get("critical_alerts_granted"),
            })
            .collect())
    }
}

// ---------------------------------------------------------------------------
// In-Memory Repository (local dev without Postgres + deterministic tests)
// ---------------------------------------------------------------------------

#[derive(Default)]
struct MemoryData {
    users_by_email: HashMap<String, CloudUser>,
    users_by_id: HashMap<Uuid, CloudUser>,
    refresh_tokens: HashMap<String, RefreshTokenRecord>,
    consents: HashMap<Uuid, Vec<SyncConsentEvent>>,
    check_ins: HashMap<Uuid, HashMap<Uuid, (CheckInRecord, DateTime<Utc>)>>,
    preferences: HashMap<Uuid, SyncPreferenceUpdate>,
    push_tokens: HashMap<(Uuid, String), PushTokenRegistration>,
}

#[derive(Default)]
pub struct InMemoryRepository {
    data: RwLock<MemoryData>,
}

#[async_trait]
impl ApiRepository for InMemoryRepository {
    fn backend_name(&self) -> &'static str {
        "in-memory"
    }

    async fn create_user(
        &self,
        id: Uuid,
        email: &str,
        password_hash: &str,
    ) -> Result<CloudUser, AppError> {
        let mut data = self.data.write().await;
        if data.users_by_email.contains_key(email) {
            return Err(AppError::Validation(
                "An account with this email already exists".to_string(),
            ));
        }
        let user = CloudUser {
            id,
            email: email.to_string(),
            password_hash: password_hash.to_string(),
        };
        data.users_by_email.insert(email.to_string(), user.clone());
        data.users_by_id.insert(id, user.clone());
        Ok(user)
    }

    async fn find_user_by_email(&self, email: &str) -> Result<Option<CloudUser>, AppError> {
        let data = self.data.read().await;
        Ok(data.users_by_email.get(email).cloned())
    }

    async fn find_user_by_id(&self, id: Uuid) -> Result<Option<CloudUser>, AppError> {
        let data = self.data.read().await;
        Ok(data.users_by_id.get(&id).cloned())
    }

    async fn save_refresh_token(
        &self,
        token_hash: &str,
        user_id: Uuid,
        device_name: &str,
        expires_at: DateTime<Utc>,
    ) -> Result<(), AppError> {
        let mut data = self.data.write().await;
        data.refresh_tokens.insert(
            token_hash.to_string(),
            RefreshTokenRecord {
                user_id,
                device_name: device_name.to_string(),
                expires_at,
                revoked: false,
            },
        );
        Ok(())
    }

    async fn consume_refresh_token(
        &self,
        token_hash: &str,
    ) -> Result<Option<RefreshTokenRecord>, AppError> {
        let mut data = self.data.write().await;
        let Some(rec) = data.refresh_tokens.get_mut(token_hash) else {
            return Ok(None);
        };
        if rec.revoked {
            return Ok(None);
        }
        rec.revoked = true;
        Ok(Some(rec.clone()))
    }

    async fn revoke_refresh_token(&self, token_hash: &str) -> Result<(), AppError> {
        let mut data = self.data.write().await;
        if let Some(rec) = data.refresh_tokens.get_mut(token_hash) {
            rec.revoked = true;
        }
        Ok(())
    }

    async fn record_consents(
        &self,
        user_id: Uuid,
        _device_id: &str,
        consents: &[SyncConsentEvent],
    ) -> Result<Option<SyncConsentEvent>, AppError> {
        let mut data = self.data.write().await;
        let list = data.consents.entry(user_id).or_default();
        list.extend(consents.iter().cloned());
        list.sort_by_key(|c| c.granted_at);
        Ok(list.last().cloned())
    }

    async fn latest_consent(&self, user_id: Uuid) -> Result<Option<SyncConsentEvent>, AppError> {
        let data = self.data.read().await;
        Ok(data
            .consents
            .get(&user_id)
            .and_then(|list| list.last().cloned()))
    }

    async fn upsert_check_ins(
        &self,
        user_id: Uuid,
        check_ins: &[CheckInRecord],
    ) -> Result<u32, AppError> {
        let mut data = self.data.write().await;
        let user_map = data.check_ins.entry(user_id).or_default();
        let now = Utc::now();
        let mut accepted = 0u32;

        for incoming in check_ins {
            match user_map.get_mut(&incoming.client_uuid) {
                Some((existing, synced_at)) => {
                    if incoming.is_confirmed {
                        existing.is_confirmed = true;
                        existing.confirmed_emotion =
                            incoming.confirmed_emotion.or(existing.confirmed_emotion);
                        existing.was_corrected = existing.was_corrected || incoming.was_corrected;
                        if incoming.user_notes.is_some() {
                            existing.user_notes = incoming.user_notes.clone();
                        }
                        *synced_at = now;
                    }
                }
                None => {
                    user_map.insert(incoming.client_uuid, (incoming.clone(), now));
                }
            }
            accepted = accepted.saturating_add(1);
        }
        Ok(accepted)
    }

    async fn list_check_ins(
        &self,
        user_id: Uuid,
        since: Option<DateTime<Utc>>,
    ) -> Result<Vec<CheckInRecord>, AppError> {
        let data = self.data.read().await;
        let Some(user_map) = data.check_ins.get(&user_id) else {
            return Ok(Vec::new());
        };
        let mut rows: Vec<CheckInRecord> = user_map
            .values()
            .filter(|(_, synced_at)| since.is_none_or(|s| *synced_at >= s))
            .map(|(rec, _)| rec.clone())
            .collect();
        rows.sort_by_key(|a| std::cmp::Reverse(a.timestamp));
        Ok(rows)
    }

    async fn merge_preferences(
        &self,
        user_id: Uuid,
        incoming: Option<&SyncPreferenceUpdate>,
    ) -> Result<Option<SyncPreferenceUpdate>, AppError> {
        let mut data = self.data.write().await;
        let existing = data.preferences.get(&user_id).cloned();
        let Some(inc) = incoming else {
            return Ok(existing);
        };
        if let Some(ref cur) = existing
            && cur.updated_at >= inc.updated_at
        {
            return Ok(Some(cur.clone()));
        }
        let merged = SyncPreferenceUpdate {
            processing_preference: inc
                .processing_preference
                .or_else(|| existing.as_ref().and_then(|e| e.processing_preference)),
            research_opted_in: inc
                .research_opted_in
                .or_else(|| existing.as_ref().and_then(|e| e.research_opted_in)),
            updated_at: inc.updated_at,
        };
        data.preferences.insert(user_id, merged.clone());
        Ok(Some(merged))
    }

    async fn delete_user(&self, user_id: Uuid) -> Result<bool, AppError> {
        let mut data = self.data.write().await;
        let Some(user) = data.users_by_id.remove(&user_id) else {
            return Ok(false);
        };
        data.users_by_email.remove(&user.email);
        data.refresh_tokens.retain(|_, v| v.user_id != user_id);
        data.consents.remove(&user_id);
        data.check_ins.remove(&user_id);
        data.preferences.remove(&user_id);
        data.push_tokens.retain(|(uid, _), _| *uid != user_id);
        Ok(true)
    }

    async fn save_push_token(
        &self,
        user_id: Uuid,
        registration: &PushTokenRegistration,
    ) -> Result<(), AppError> {
        let mut data = self.data.write().await;
        data.push_tokens.insert(
            (user_id, registration.device_id.clone()),
            registration.clone(),
        );
        Ok(())
    }

    async fn list_push_tokens(&self, user_id: Uuid) -> Result<Vec<PushTokenRegistration>, AppError> {
        let data = self.data.read().await;
        Ok(data
            .push_tokens
            .iter()
            .filter(|((uid, _), _)| *uid == user_id)
            .map(|(_, reg)| reg.clone())
            .collect())
    }
}
