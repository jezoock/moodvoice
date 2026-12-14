use std::time::Duration;

use chrono::{Duration as ChronoDuration, Utc};
use mv_shared::{
    AppError, AuthTokensResponse, CrisisHotline, LoginRequest, RefreshTokenRequest,
    RegisterRequest, SyncPushRequest, SyncResponse, SyncStatus,
};
use reqwest::Client;

use crate::db::{CloudSession, EncryptedStore};

const SYNC_TIMEOUT: Duration = Duration::from_secs(8);
const HEALTH_TIMEOUT: Duration = Duration::from_secs(2);

/// Cross-device Cloud Auth & Sync HTTP client talking to `services/api` (Epic 7 / Story 7.6).
#[derive(Clone)]
pub struct CloudSyncClient {
    base_url: String,
    http: Client,
    health_http: Client,
}

impl CloudSyncClient {
    pub fn new(base_url: impl Into<String>) -> Result<Self, AppError> {
        let http = Client::builder()
            .timeout(SYNC_TIMEOUT)
            .build()
            .map_err(|e| AppError::Network(format!("Failed to build sync HTTP client: {e}")))?;
        let health_http = Client::builder()
            .timeout(HEALTH_TIMEOUT)
            .build()
            .map_err(|e| AppError::Network(format!("Failed to build health HTTP client: {e}")))?;
        Ok(Self {
            base_url: base_url.into().trim_end_matches('/').to_string(),
            http,
            health_http,
        })
    }

    pub fn base_url(&self) -> &str {
        &self.base_url
    }

    /// Lightweight connectivity probe (`GET /health`) with 2s timeout.
    pub async fn check_health(&self) -> bool {
        let url = format!("{}/health", self.base_url);
        matches!(self.health_http.get(&url).send().await, Ok(resp) if resp.status().is_success())
    }

    pub async fn register(
        &self,
        store: &EncryptedStore,
        email: &str,
        password: &str,
        device_name: &str,
    ) -> Result<SyncStatus, AppError> {
        let url = format!("{}/v1/auth/register", self.base_url);
        let resp = self
            .http
            .post(&url)
            .json(&RegisterRequest {
                email: email.to_string(),
                password: password.to_string(),
                device_name: device_name.to_string(),
            })
            .send()
            .await
            .map_err(|e| AppError::Network(format!("Could not reach MoodVoice Cloud: {e}")))?;

        let tokens = decode_response::<AuthTokensResponse>(resp).await?;
        store.save_cloud_session(&CloudSession::from_tokens(&tokens, &self.base_url))?;
        // Immediately perform initial cross-device sync after account creation
        self.sync_now(store).await
    }

    pub async fn login(
        &self,
        store: &EncryptedStore,
        email: &str,
        password: &str,
        device_name: &str,
    ) -> Result<SyncStatus, AppError> {
        let url = format!("{}/v1/auth/login", self.base_url);
        let resp = self
            .http
            .post(&url)
            .json(&LoginRequest {
                email: email.to_string(),
                password: password.to_string(),
                device_name: device_name.to_string(),
            })
            .send()
            .await
            .map_err(|e| AppError::Network(format!("Could not reach MoodVoice Cloud: {e}")))?;

        let tokens = decode_response::<AuthTokensResponse>(resp).await?;
        store.save_cloud_session(&CloudSession::from_tokens(&tokens, &self.base_url))?;
        self.sync_now(store).await
    }

    pub async fn logout(&self, store: &EncryptedStore) -> Result<SyncStatus, AppError> {
        if let Some(session) = store.load_cloud_session()? {
            let url = format!("{}/v1/auth/logout", self.base_url);
            let _ = self
                .http
                .post(&url)
                .json(&RefreshTokenRequest {
                    refresh_token: session.refresh_token,
                })
                .send()
                .await;
        }
        store.clear_cloud_session()?;
        let is_online = self.check_health().await;
        self.status(store, is_online)
    }

    /// Runs a full idempotent sync cycle (Story 7.6 / NFR22):
    /// 1. Refreshes short-lived JWT automatically if near expiry.
    /// 2. Uploads unsynced check-ins (append-only) + BIPA consent events + preference timestamps.
    /// 3. Merges remote check-ins from other devices & applies server-wins preferences.
    /// 4. Refreshes cached crisis hotlines from `/v1/hotlines` (Story 7.7).
    pub async fn sync_now(&self, store: &EncryptedStore) -> Result<SyncStatus, AppError> {
        let Some(mut session) = store.load_cloud_session()? else {
            let is_online = self.check_health().await;
            return self.status(store, is_online);
        };

        // Refresh short-lived JWT if within 5 minutes of expiration (NFR12)
        if session.access_expires_at <= Utc::now() + ChronoDuration::minutes(5) {
            match self.refresh_session(&session.refresh_token).await {
                Ok(tokens) => {
                    session = CloudSession::from_tokens(&tokens, &self.base_url);
                    store.save_cloud_session(&session)?;
                }
                Err(err) => {
                    store.record_sync_error(&err.to_string())?;
                    return Err(err);
                }
            }
        }

        let device_id = store.get_or_create_device_id()?;
        let pending_check_ins = store.unsynced_check_ins()?;
        let pending_uuids: Vec<uuid::Uuid> =
            pending_check_ins.iter().map(|c| c.client_uuid).collect();
        let pending_consents = store.unsynced_consents()?;
        let consent_ids: Vec<i64> = pending_consents.iter().map(|(id, _)| *id).collect();
        let consent_events: Vec<_> = pending_consents.into_iter().map(|(_, ev)| ev).collect();
        let pref_update = store.local_preference_update()?;

        let req_payload = SyncPushRequest {
            device_id,
            check_ins: pending_check_ins,
            consents: consent_events,
            preference_update: pref_update,
            since: None,
        };

        let sync_url = format!("{}/v1/sync", self.base_url);
        let resp = match self
            .http
            .post(&sync_url)
            .bearer_auth(&session.access_token)
            .json(&req_payload)
            .send()
            .await
        {
            Ok(r) => r,
            Err(e) => {
                let msg = format!("Offline or sync unreachable: {e}");
                store.record_sync_error(&msg)?;
                return self.status(store, false);
            }
        };

        let sync_resp = match decode_response::<SyncResponse>(resp).await {
            Ok(parsed) => parsed,
            Err(err) => {
                store.record_sync_error(&err.to_string())?;
                return Err(err);
            }
        };

        // Mark local items synced ONLY after server acknowledged them (NFR22 zero data loss)
        store.mark_check_ins_synced(&pending_uuids)?;
        store.mark_consents_synced(&consent_ids)?;
        store.upsert_remote_check_ins(&sync_resp.check_ins)?;
        if let Some(ref server_pref) = sync_resp.server_preferences {
            store.apply_server_preferences(server_pref)?;
        }

        // Refresh cached crisis hotlines silently while online (Story 7.7)
        let hotlines_url = format!("{}/v1/hotlines", self.base_url);
        if let Ok(h_resp) = self.health_http.get(&hotlines_url).send().await
            && h_resp.status().is_success()
            && let Ok(hotlines) = h_resp.json::<Vec<CrisisHotline>>().await
        {
            let _ = store.update_cached_hotlines(&hotlines);
        }

        store.record_sync_success(sync_resp.synced_at)?;
        self.status(store, true)
    }

    pub fn status(&self, store: &EncryptedStore, is_online: bool) -> Result<SyncStatus, AppError> {
        let session = store.load_cloud_session()?;
        let pending_count = store.pending_sync_count()?;
        let last_synced_at = store.last_synced_at()?;
        let last_error = store.last_sync_error()?;

        Ok(SyncStatus {
            is_online,
            is_signed_in: session.is_some(),
            cloud_email: session.as_ref().map(|s| s.email.clone()),
            cloud_api_url: session
                .map(|s| s.api_url)
                .unwrap_or_else(|| self.base_url.clone()),
            pending_count,
            last_synced_at,
            last_error,
        })
    }

    /// Dispatches Trusted Circle crisis notifications via Axum API (Twilio/MessageBird redundant
    /// router) with graceful offline fallback to manual 1-tap SMS and local audit logging (Story 4.6).
    pub async fn notify_trusted_circle(
        &self,
        store: &EncryptedStore,
        request: &mv_shared::TrustedCircleAlertRequest,
    ) -> Result<mv_shared::TrustedCircleAlertResult, AppError> {
        if !request.user_confirmed {
            return Err(AppError::Validation(
                "User confirmation is required before notifying Trusted Circle contacts"
                    .to_string(),
            ));
        }
        if request.contacts.is_empty() {
            return Err(AppError::Validation(
                "No Trusted Circle contacts configured to notify".to_string(),
            ));
        }

        if let Some(session) = store.load_cloud_session()? {
            let url = format!("{}/v1/crisis/notify", self.base_url);
            if let Ok(resp) = self
                .http
                .post(&url)
                .bearer_auth(&session.access_token)
                .json(request)
                .send()
                .await
                && resp.status().is_success()
                && let Ok(mut remote) = resp.json::<mv_shared::TrustedCircleAlertResult>().await
            {
                let audit = store.record_crisis_audit(
                    "trusted_circle_notified",
                    request.severity,
                    &format!(
                        "Notified {} contact(s) via {}",
                        remote.sent_count,
                        remote.delivered_channels.join(", ")
                    ),
                )?;
                remote.audit_entry = audit;
                return Ok(remote);
            }
        }

        // Graceful offline/local fallback (Story 7.4 / 4.6): audit locally and signal manual SMS
        let audit = store.record_crisis_audit(
            "trusted_circle_manual_fallback",
            request.severity,
            &format!(
                "Cloud SMS unavailable; prepared manual call/SMS for {} contact(s).",
                request.contacts.len()
            ),
        )?;
        Ok(mv_shared::TrustedCircleAlertResult {
            sent_count: 0,
            delivered_channels: vec!["manual_sms_fallback".to_string()],
            fallback_manual_sms: true,
            audit_entry: audit,
        })
    }

    /// Deletes the remote cloud account if signed in and wipes all local encrypted SQLCipher data (Story 5.3).
    pub async fn delete_all_data(
        &self,
        store: &EncryptedStore,
    ) -> Result<mv_shared::DeleteAccountResult, AppError> {
        let mut cloud_deleted = false;
        if let Some(session) = store.load_cloud_session()? {
            let url = format!("{}/v1/account", self.base_url);
            if let Ok(resp) = self
                .http
                .delete(&url)
                .bearer_auth(&session.access_token)
                .send()
                .await
                && (resp.status().is_success() || resp.status().as_u16() == 404)
            {
                cloud_deleted = true;
            }
        }

        store.delete_all_local_data()?;
        let message = if cloud_deleted {
            "All local SQLCipher data and cloud account records have been permanently deleted."
                .to_string()
        } else {
            "All local SQLCipher vault records have been permanently wiped.".to_string()
        };

        Ok(mv_shared::DeleteAccountResult {
            local_wiped: true,
            cloud_deleted,
            message,
        })
    }

    /// Registers an APNs / FCM / desktop push token with `services/api` for scheduled reminders & critical alerts (NFR37).
    pub async fn register_push_token(
        &self,
        store: &EncryptedStore,
        registration: &mv_shared::PushTokenRegistration,
    ) -> Result<bool, AppError> {
        let Some(session) = store.load_cloud_session()? else {
            return Ok(false);
        };
        let url = format!("{}/v1/devices/push-token", self.base_url);
        let resp = self
            .http
            .post(&url)
            .bearer_auth(&session.access_token)
            .json(registration)
            .send()
            .await
            .map_err(|e| AppError::Network(format!("Push token registration failed: {e}")))?;
        Ok(resp.status().is_success())
    }

    async fn refresh_session(&self, refresh_token: &str) -> Result<AuthTokensResponse, AppError> {
        let url = format!("{}/v1/auth/refresh", self.base_url);
        let resp = self
            .http
            .post(&url)
            .json(&RefreshTokenRequest {
                refresh_token: refresh_token.to_string(),
            })
            .send()
            .await
            .map_err(|e| AppError::Network(format!("Token refresh network error: {e}")))?;
        decode_response::<AuthTokensResponse>(resp).await
    }
}

async fn decode_response<T: serde::de::DeserializeOwned>(
    resp: reqwest::Response,
) -> Result<T, AppError> {
    let status = resp.status();
    if status.is_success() {
        return resp
            .json::<T>()
            .await
            .map_err(|e| AppError::Network(format!("Failed to decode API response: {e}")));
    }
    let body = resp.text().await.unwrap_or_default();
    if let Ok(app_err) = serde_json::from_str::<AppError>(&body) {
        return Err(app_err);
    }
    Err(AppError::Network(format!("HTTP {status}: {body}")))
}
