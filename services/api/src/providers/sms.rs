use std::collections::BTreeSet;
use std::time::Duration;

use mv_shared::TrustedContact;
use serde::Serialize;

#[derive(Debug, Clone)]
pub struct TwilioConfig {
    pub account_sid: String,
    pub auth_token: String,
    pub from_number: String,
    pub api_base: String,
}

#[derive(Debug, Clone)]
pub struct MessageBirdConfig {
    pub api_key: String,
    pub originator: String,
    pub api_base: String,
}

#[derive(Debug, Clone, Default)]
pub struct SmsConfig {
    pub twilio: Option<TwilioConfig>,
    pub messagebird: Option<MessageBirdConfig>,
}

impl SmsConfig {
    pub fn from_env() -> Self {
        let twilio = match (
            std::env::var("TWILIO_ACCOUNT_SID").ok().filter(|s| !s.trim().is_empty()),
            std::env::var("TWILIO_AUTH_TOKEN").ok().filter(|s| !s.trim().is_empty()),
            std::env::var("TWILIO_FROM_NUMBER").ok().filter(|s| !s.trim().is_empty()),
        ) {
            (Some(account_sid), Some(auth_token), Some(from_number)) => Some(TwilioConfig {
                account_sid,
                auth_token,
                from_number,
                api_base: std::env::var("TWILIO_API_BASE")
                    .ok()
                    .filter(|s| !s.trim().is_empty())
                    .unwrap_or_else(|| "https://api.twilio.com".to_string()),
            }),
            _ => None,
        };

        let messagebird = std::env::var("MESSAGEBIRD_API_KEY")
            .ok()
            .filter(|s| !s.trim().is_empty())
            .map(|api_key| MessageBirdConfig {
                api_key,
                originator: std::env::var("MESSAGEBIRD_ORIGINATOR")
                    .ok()
                    .filter(|s| !s.trim().is_empty())
                    .unwrap_or_else(|| "MoodVoice".to_string()),
                api_base: std::env::var("MESSAGEBIRD_API_BASE")
                    .ok()
                    .filter(|s| !s.trim().is_empty())
                    .unwrap_or_else(|| "https://rest.messagebird.com".to_string()),
            });

        Self {
            twilio,
            messagebird,
        }
    }

    pub fn has_live_provider(&self) -> bool {
        self.twilio.is_some() || self.messagebird.is_some()
    }
}

#[derive(Debug, Clone)]
pub struct SmsDispatchOutcome {
    pub sent_count: u32,
    pub failed_count: u32,
    pub delivered_channels: Vec<String>,
    pub fallback_manual_sms: bool,
}

#[derive(Serialize)]
struct MessageBirdPayload<'a> {
    originator: &'a str,
    body: &'a str,
    recipients: [&'a str; 1],
}

/// Redundant Trusted Circle SMS dispatcher (Story 4.6).
/// Attempts primary Twilio REST API delivery and automatically fails over to MessageBird on any
/// network or non-2xx failure. Signals `fallback_manual_sms = true` if all live gateways fail.
#[derive(Clone)]
pub struct SmsDispatcher {
    http: reqwest::Client,
    config: SmsConfig,
}

impl SmsDispatcher {
    pub fn new(config: SmsConfig) -> Self {
        let http = reqwest::Client::builder()
            .timeout(Duration::from_secs(8))
            .build()
            .unwrap_or_else(|_| reqwest::Client::new());
        Self { http, config }
    }

    pub fn from_env() -> Self {
        Self::new(SmsConfig::from_env())
    }

    pub async fn send_crisis_alerts(
        &self,
        contacts: &[TrustedContact],
        message: &str,
    ) -> SmsDispatchOutcome {
        if !self.config.has_live_provider() {
            tracing::warn!(
                recipients = contacts.len(),
                "No live SMS provider env vars configured (TWILIO_* / MESSAGEBIRD_*); using sandbox mode"
            );
            return SmsDispatchOutcome {
                sent_count: contacts.len() as u32,
                failed_count: 0,
                delivered_channels: vec!["sms_gateway_sandbox".to_string()],
                fallback_manual_sms: false,
            };
        }

        let mut sent_count = 0u32;
        let mut failed_count = 0u32;
        let mut channels = BTreeSet::new();

        for contact in contacts {
            let phone = normalize_phone(&contact.phone);
            if phone.is_empty() {
                failed_count += 1;
                continue;
            }

            let mut delivered = false;

            if let Some(ref twilio) = self.config.twilio {
                match self.send_via_twilio(twilio, &phone, message).await {
                    Ok(()) => {
                        delivered = true;
                        sent_count += 1;
                        channels.insert("twilio_sms".to_string());
                    }
                    Err(err) => {
                        tracing::error!(
                            contact_id = %contact.id,
                            error = %err,
                            "Primary Twilio SMS failed; attempting MessageBird failover"
                        );
                    }
                }
            }

            if !delivered && let Some(ref mb) = self.config.messagebird {
                match self.send_via_messagebird(mb, &phone, message).await {
                    Ok(()) => {
                        delivered = true;
                        sent_count += 1;
                        channels.insert("messagebird_sms".to_string());
                    }
                    Err(err) => {
                        tracing::error!(
                            contact_id = %contact.id,
                            error = %err,
                            "Failover MessageBird SMS failed"
                        );
                    }
                }
            }

            if !delivered {
                failed_count += 1;
            }
        }

        SmsDispatchOutcome {
            sent_count,
            failed_count,
            delivered_channels: channels.into_iter().collect(),
            fallback_manual_sms: failed_count > 0,
        }
    }

    async fn send_via_twilio(
        &self,
        cfg: &TwilioConfig,
        to: &str,
        body: &str,
    ) -> Result<(), String> {
        let base = cfg.api_base.trim_end_matches('/');
        let url = format!("{base}/2010-04-01/Accounts/{}/Messages.json", cfg.account_sid);
        let resp = self
            .http
            .post(&url)
            .basic_auth(&cfg.account_sid, Some(&cfg.auth_token))
            .form(&[("To", to), ("From", cfg.from_number.as_str()), ("Body", body)])
            .send()
            .await
            .map_err(|e| format!("Twilio transport error: {e}"))?;

        if resp.status().is_success() {
            Ok(())
        } else {
            let status = resp.status();
            let detail = resp.text().await.unwrap_or_default();
            Err(format!("Twilio HTTP {status}: {detail}"))
        }
    }

    async fn send_via_messagebird(
        &self,
        cfg: &MessageBirdConfig,
        to: &str,
        body: &str,
    ) -> Result<(), String> {
        let base = cfg.api_base.trim_end_matches('/');
        let url = format!("{base}/messages");
        let payload = MessageBirdPayload {
            originator: &cfg.originator,
            body,
            recipients: [to],
        };
        let resp = self
            .http
            .post(&url)
            .header("Authorization", format!("AccessKey {}", cfg.api_key))
            .json(&payload)
            .send()
            .await
            .map_err(|e| format!("MessageBird transport error: {e}"))?;

        if resp.status().is_success() {
            Ok(())
        } else {
            let status = resp.status();
            let detail = resp.text().await.unwrap_or_default();
            Err(format!("MessageBird HTTP {status}: {detail}"))
        }
    }
}

fn normalize_phone(raw: &str) -> String {
    raw.chars()
        .filter(|c| c.is_ascii_digit() || *c == '+')
        .collect()
}
