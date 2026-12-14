use std::collections::BTreeSet;
use std::time::Duration;

use chrono::Utc;
use jsonwebtoken::{Algorithm, EncodingKey, Header, encode};
use mv_shared::{NotificationCategory, PushTokenRegistration};
use serde::{Deserialize, Serialize};
use serde_json::json;

#[derive(Debug, Clone)]
pub struct FcmConfig {
    pub project_id: String,
    pub access_token: String,
    pub api_base: String,
}

#[derive(Debug, Clone)]
pub struct ApnsConfig {
    pub bundle_id: String,
    /// Pre-signed APNs bearer JWT (takes precedence when set) OR minted on demand from `key_pem`.
    pub bearer_token: Option<String>,
    pub key_pem: Option<String>,
    pub key_id: Option<String>,
    pub team_id: Option<String>,
    pub api_base: String,
}

#[derive(Debug, Clone, Default)]
pub struct PushConfig {
    pub fcm: Option<FcmConfig>,
    pub apns: Option<ApnsConfig>,
}

impl PushConfig {
    pub fn from_env() -> Self {
        let fcm = match (
            std::env::var("FCM_PROJECT_ID").ok().filter(|s| !s.trim().is_empty()),
            std::env::var("FCM_ACCESS_TOKEN").ok().filter(|s| !s.trim().is_empty()),
        ) {
            (Some(project_id), Some(access_token)) => Some(FcmConfig {
                project_id,
                access_token,
                api_base: std::env::var("FCM_API_BASE")
                    .ok()
                    .filter(|s| !s.trim().is_empty())
                    .unwrap_or_else(|| "https://fcm.googleapis.com".to_string()),
            }),
            _ => None,
        };

        let bearer_token = std::env::var("APNS_AUTH_TOKEN")
            .ok()
            .filter(|s| !s.trim().is_empty());
        let key_pem = std::env::var("APNS_KEY_PEM")
            .ok()
            .filter(|s| !s.trim().is_empty());
        let key_id = std::env::var("APNS_KEY_ID")
            .ok()
            .filter(|s| !s.trim().is_empty());
        let team_id = std::env::var("APNS_TEAM_ID")
            .ok()
            .filter(|s| !s.trim().is_empty());

        let has_apns_creds =
            bearer_token.is_some() || (key_pem.is_some() && key_id.is_some() && team_id.is_some());

        let apns = if has_apns_creds {
            let sandbox = std::env::var("APNS_SANDBOX")
                .ok()
                .is_some_and(|v| v == "1" || v.eq_ignore_ascii_case("true"));
            let default_base = if sandbox {
                "https://api.sandbox.push.apple.com"
            } else {
                "https://api.push.apple.com"
            };
            Some(ApnsConfig {
                bundle_id: std::env::var("APNS_BUNDLE_ID")
                    .ok()
                    .filter(|s| !s.trim().is_empty())
                    .unwrap_or_else(|| "com.moodvoice.app".to_string()),
                bearer_token,
                key_pem,
                key_id,
                team_id,
                api_base: std::env::var("APNS_API_BASE")
                    .ok()
                    .filter(|s| !s.trim().is_empty())
                    .unwrap_or_else(|| default_base.to_string()),
            })
        } else {
            None
        };

        Self { fcm, apns }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PushDispatchRequest {
    pub category: NotificationCategory,
    pub title: String,
    pub body: String,
    pub deep_link: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PushDispatchSummary {
    pub attempted: u32,
    pub delivered: u32,
    pub failed: u32,
    pub channels: Vec<String>,
}

#[derive(Serialize)]
struct ApnsJwtClaims<'a> {
    iss: &'a str,
    iat: i64,
}

/// Real APNs (iOS Critical Alerts + Quiet Coach) and FCM HTTP v1 (Android high-priority crisis
/// channel + standard quiet channel) dispatcher (Stories 6.1–6.6 / NFR37).
#[derive(Clone)]
pub struct PushDispatcher {
    http: reqwest::Client,
    config: PushConfig,
}

impl PushDispatcher {
    pub fn new(config: PushConfig) -> Self {
        let http = reqwest::Client::builder()
            .timeout(Duration::from_secs(8))
            .build()
            .unwrap_or_else(|_| reqwest::Client::new());
        Self { http, config }
    }

    pub fn from_env() -> Self {
        Self::new(PushConfig::from_env())
    }

    pub async fn dispatch_to_devices(
        &self,
        devices: &[PushTokenRegistration],
        req: &PushDispatchRequest,
    ) -> PushDispatchSummary {
        let mut attempted = 0u32;
        let mut delivered = 0u32;
        let mut failed = 0u32;
        let mut channels = BTreeSet::new();
        let is_crisis = req.category == NotificationCategory::CrisisCheckIn;

        for device in devices {
            attempted += 1;
            match device.platform.to_ascii_lowercase().as_str() {
                "ios" => match &self.config.apns {
                    Some(apns) => {
                        match self.send_apns(apns, device, req, is_crisis).await {
                            Ok(()) => {
                                delivered += 1;
                                channels.insert(if is_crisis && device.critical_alerts_granted {
                                    "apns_critical".to_string()
                                } else {
                                    "apns".to_string()
                                });
                            }
                            Err(err) => {
                                failed += 1;
                                tracing::error!(device_id = %device.device_id, error = %err, "APNs delivery failed");
                            }
                        }
                    }
                    None => {
                        delivered += 1;
                        channels.insert("apns_sandbox".to_string());
                    }
                },
                "android" => match &self.config.fcm {
                    Some(fcm) => match self.send_fcm(fcm, device, req, is_crisis).await {
                        Ok(()) => {
                            delivered += 1;
                            channels.insert(if is_crisis {
                                "fcm_high_priority".to_string()
                            } else {
                                "fcm".to_string()
                            });
                        }
                        Err(err) => {
                            failed += 1;
                            tracing::error!(device_id = %device.device_id, error = %err, "FCM v1 delivery failed");
                        }
                    },
                    None => {
                        delivered += 1;
                        channels.insert("fcm_sandbox".to_string());
                    }
                },
                _ => {
                    delivered += 1;
                    channels.insert("desktop_local".to_string());
                }
            }
        }

        PushDispatchSummary {
            attempted,
            delivered,
            failed,
            channels: channels.into_iter().collect(),
        }
    }

    async fn send_fcm(
        &self,
        cfg: &FcmConfig,
        device: &PushTokenRegistration,
        req: &PushDispatchRequest,
        is_crisis: bool,
    ) -> Result<(), String> {
        let base = cfg.api_base.trim_end_matches('/');
        let url = format!("{base}/v1/projects/{}/messages:send", cfg.project_id);
        let channel_id = if is_crisis {
            "moodvoice_crisis_override"
        } else {
            "moodvoice_quiet_coach"
        };
        let priority = if is_crisis { "HIGH" } else { "NORMAL" };

        let payload = json!({
            "message": {
                "token": device.token,
                "notification": {
                    "title": req.title,
                    "body": req.body,
                },
                "data": {
                    "deep_link": req.deep_link,
                    "category": format!("{:?}", req.category),
                },
                "android": {
                    "priority": priority,
                    "notification": {
                        "channel_id": channel_id,
                    }
                }
            }
        });

        let resp = self
            .http
            .post(&url)
            .bearer_auth(&cfg.access_token)
            .json(&payload)
            .send()
            .await
            .map_err(|e| format!("FCM transport error: {e}"))?;

        if resp.status().is_success() {
            Ok(())
        } else {
            let status = resp.status();
            let detail = resp.text().await.unwrap_or_default();
            Err(format!("FCM HTTP {status}: {detail}"))
        }
    }

    async fn send_apns(
        &self,
        cfg: &ApnsConfig,
        device: &PushTokenRegistration,
        req: &PushDispatchRequest,
        is_crisis: bool,
    ) -> Result<(), String> {
        let token = resolve_apns_bearer(cfg)?;
        let base = cfg.api_base.trim_end_matches('/');
        let url = format!("{base}/3/device/{}", device.token);

        let use_critical = is_crisis && device.critical_alerts_granted;
        let apns_priority = if is_crisis { "10" } else { "5" };

        let aps = if use_critical {
            json!({
                "alert": { "title": req.title, "body": req.body },
                "interruption-level": "critical",
                "sound": { "critical": 1, "name": "default", "volume": 0.85 }
            })
        } else {
            json!({
                "alert": { "title": req.title, "body": req.body },
                "interruption-level": if is_crisis { "time-sensitive" } else { "passive" },
                "sound": "default"
            })
        };

        let payload = json!({
            "aps": aps,
            "deep_link": req.deep_link,
        });

        let resp = self
            .http
            .post(&url)
            .header("authorization", format!("bearer {token}"))
            .header("apns-topic", &cfg.bundle_id)
            .header("apns-push-type", "alert")
            .header("apns-priority", apns_priority)
            .json(&payload)
            .send()
            .await
            .map_err(|e| format!("APNs transport error: {e}"))?;

        if resp.status().is_success() {
            Ok(())
        } else {
            let status = resp.status();
            let detail = resp.text().await.unwrap_or_default();
            Err(format!("APNs HTTP {status}: {detail}"))
        }
    }
}

fn resolve_apns_bearer(cfg: &ApnsConfig) -> Result<String, String> {
    if let Some(ref bearer) = cfg.bearer_token {
        return Ok(bearer.clone());
    }
    let (Some(pem), Some(kid), Some(team_id)) = (&cfg.key_pem, &cfg.key_id, &cfg.team_id) else {
        return Err("APNs credentials incomplete (set APNS_AUTH_TOKEN or APNS_KEY_PEM + APNS_KEY_ID + APNS_TEAM_ID)".to_string());
    };
    let mut header = Header::new(Algorithm::ES256);
    header.kid = Some(kid.clone());
    let claims = ApnsJwtClaims {
        iss: team_id,
        iat: Utc::now().timestamp(),
    };
    let key = EncodingKey::from_ec_pem(pem.as_bytes())
        .map_err(|e| format!("Invalid APNs ES256 private key PEM: {e}"))?;
    encode(&header, &claims, &key).map_err(|e| format!("Failed to sign APNs JWT: {e}"))
}
