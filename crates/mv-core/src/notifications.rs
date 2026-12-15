use std::path::Path;

use chrono::Utc;
use mv_shared::{
    AppError, CheckInRecord, NotificationCategory, NotificationEvaluation, NotificationSettings,
    WidgetSnapshot,
};

use crate::emotion::calculate_baseline;

/// Parses `"HH:MM"` into minutes since midnight (`0..1440`).
pub fn parse_hhmm(value: &str) -> Option<u16> {
    let mut parts = value.trim().split(':');
    let h: u16 = parts.next()?.parse().ok()?;
    let m: u16 = parts.next()?.parse().ok()?;
    if h < 24 && m < 60 {
        Some(h * 60 + m)
    } else {
        None
    }
}

/// Evaluates whether `now_minutes` falls inside `[start, end)`, supporting overnight wrap-around
/// such as default Quiet Hours `22:00` -> `07:00` (Story 6.5).
pub fn is_within_quiet_hours(now_minutes: u16, start_hhmm: &str, end_hhmm: &str) -> bool {
    let (Some(start), Some(end)) = (parse_hhmm(start_hhmm), parse_hhmm(end_hhmm)) else {
        return false;
    };
    if start == end {
        return false;
    }
    if start < end {
        now_minutes >= start && now_minutes < end
    } else {
        // Overnight window (e.g. 22:00 -> 07:00)
        now_minutes >= start || now_minutes < end
    }
}

fn is_fr(locale: &str) -> bool {
    locale.trim().to_ascii_lowercase().starts_with("fr")
}

/// Evaluates whether a notification should be delivered right now (English default).
pub fn evaluate_notification(
    settings: &NotificationSettings,
    category: NotificationCategory,
    local_hour: u8,
    local_minute: u8,
    system_dnd_active: bool,
    non_crisis_sent_today: u32,
    context_hint: Option<&str>,
) -> NotificationEvaluation {
    evaluate_notification_localized(
        settings,
        category,
        local_hour,
        local_minute,
        system_dnd_active,
        non_crisis_sent_today,
        context_hint,
        "en",
    )
}

/// Evaluates Quiet Coach notification policy with French (`"fr"`) or English (`"en"`) copy & reasons.
#[allow(clippy::too_many_arguments)]
pub fn evaluate_notification_localized(
    settings: &NotificationSettings,
    category: NotificationCategory,
    local_hour: u8,
    local_minute: u8,
    system_dnd_active: bool,
    non_crisis_sent_today: u32,
    context_hint: Option<&str>,
    locale: &str,
) -> NotificationEvaluation {
    let fr = is_fr(locale);
    let (title, body, deep_link) = compose_copy(category, context_hint, fr);

    let enabled = match category {
        NotificationCategory::MorningReminder => settings.morning_reminder_enabled,
        NotificationCategory::PatternInsight => settings.pattern_insights_enabled,
        NotificationCategory::WeeklySummary => settings.weekly_summary_enabled,
        NotificationCategory::CrisisCheckIn => settings.crisis_check_ins_enabled,
    };

    if !enabled {
        return NotificationEvaluation {
            category,
            allowed: false,
            bypasses_dnd: false,
            title,
            body,
            deep_link,
            reason: if fr {
                "Cette catégorie de notification est actuellement désactivée dans vos réglages Quiet Coach."
                    .to_string()
            } else {
                format!(
                    "{} notifications are currently turned off in your Quiet Coach settings.",
                    category.as_str().replace('_', " ")
                )
            },
        };
    }

    let now_mins = u16::from(local_hour.min(23)) * 60 + u16::from(local_minute.min(59));
    let in_quiet = settings.quiet_hours_enabled
        && is_within_quiet_hours(
            now_mins,
            &settings.quiet_hours_start,
            &settings.quiet_hours_end,
        );
    let dnd_blocked = settings.respect_system_dnd && system_dnd_active;

    // Story 6.6: Crisis override bypasses both DND and app quiet hours when enabled
    if category.is_crisis() {
        if settings.crisis_dnd_override {
            return NotificationEvaluation {
                category,
                allowed: true,
                bypasses_dnd: in_quiet || dnd_blocked,
                title,
                body,
                deep_link,
                reason: if in_quiet || dnd_blocked {
                    if fr {
                        "Envoyée immédiatement via la priorité alerte de crise (contourne Heures calmes / NPD)."
                            .to_string()
                    } else {
                        "Delivered immediately via Crisis Notification Override (bypasses Quiet Hours / DND)."
                            .to_string()
                    }
                } else if fr {
                    "Contrôle de sécurité envoyé immédiatement.".to_string()
                } else {
                    "Crisis safety check delivered immediately.".to_string()
                },
            };
        }

        if dnd_blocked || in_quiet {
            return NotificationEvaluation {
                category,
                allowed: false,
                bypasses_dnd: false,
                title,
                body,
                deep_link,
                reason: if fr {
                    "Retenue car la priorité alerte de crise a été explicitement désactivée."
                        .to_string()
                } else {
                    "Held because Crisis Notification Override was explicitly disabled by user."
                        .to_string()
                },
            };
        }

        return NotificationEvaluation {
            category,
            allowed: true,
            bypasses_dnd: false,
            title,
            body,
            deep_link,
            reason: if fr {
                "Contrôle de sécurité envoyé.".to_string()
            } else {
                "Crisis safety check delivered.".to_string()
            },
        };
    }

    // Story 6.5 (FR56): Max 1 non-crisis notification per day
    if non_crisis_sent_today >= 1 {
        return NotificationEvaluation {
            category,
            allowed: false,
            bypasses_dnd: false,
            title,
            body,
            deep_link,
            reason: if fr {
                "Retenue par le plafond quotidien Quiet Coach (max 1 notification non urgente par jour)."
                    .to_string()
            } else {
                "Held by Quiet Coach daily cap (max 1 non-crisis notification per day).".to_string()
            },
        };
    }

    if dnd_blocked {
        return NotificationEvaluation {
            category,
            allowed: false,
            bypasses_dnd: false,
            title,
            body,
            deep_link,
            reason: if fr {
                "Retenue pendant le mode Ne pas déranger du système ; mise en file jusqu'à 24 heures."
                    .to_string()
            } else {
                "Held while system Do Not Disturb is active; queued for up to 24 hours.".to_string()
            },
        };
    }

    if in_quiet {
        return NotificationEvaluation {
            category,
            allowed: false,
            bypasses_dnd: false,
            title,
            body,
            deep_link,
            reason: if fr {
                format!(
                    "Retenue pendant les Heures calmes ({}–{}) ; mise en attente jusqu'à {}.",
                    settings.quiet_hours_start, settings.quiet_hours_end, settings.quiet_hours_end
                )
            } else {
                format!(
                    "Held during Quiet Hours ({}–{}); queued until {}.",
                    settings.quiet_hours_start, settings.quiet_hours_end, settings.quiet_hours_end
                )
            },
        };
    }

    NotificationEvaluation {
        category,
        allowed: true,
        bypasses_dnd: false,
        title,
        body,
        deep_link,
        reason: if fr {
            "Éligible pour un envoi calme immédiat.".to_string()
        } else {
            "Eligible for immediate quiet delivery.".to_string()
        },
    }
}

fn compose_copy(
    category: NotificationCategory,
    hint: Option<&str>,
    fr: bool,
) -> (String, String, String) {
    if fr {
        return match category {
            NotificationCategory::MorningReminder => (
                "Disponibilité matinale".to_string(),
                "Bonjour. Prêt(e) pour votre check-in vocal ?".to_string(),
                "moodvoice://check-in".to_string(),
            ),
            NotificationCategory::PatternInsight => (
                "Tendance émotionnelle".to_string(),
                hint.filter(|s| !s.trim().is_empty())
                    .unwrap_or("Votre rythme émotionnel récent présente une tendance utile à consulter.")
                    .to_string(),
                "moodvoice://history".to_string(),
            ),
            NotificationCategory::WeeklySummary => (
                "Résumé hebdomadaire".to_string(),
                hint.filter(|s| !s.trim().is_empty())
                    .unwrap_or("Votre résumé émotionnel de la semaine est prêt.")
                    .to_string(),
                "moodvoice://history".to_string(),
            ),
            NotificationCategory::CrisisCheckIn => (
                "Contrôle bienveillant".to_string(),
                hint.filter(|s| !s.trim().is_empty())
                    .unwrap_or("Petit contrôle en douceur — allez-vous bien en ce moment ? Un soutien reste à un tap.")
                    .to_string(),
                "moodvoice://crisis".to_string(),
            ),
        };
    }

    match category {
        NotificationCategory::MorningReminder => (
            "Morning Readiness".to_string(),
            "Good morning. Ready for your check-in?".to_string(),
            "moodvoice://check-in".to_string(),
        ),
        NotificationCategory::PatternInsight => (
            "Emotional Pattern Insight".to_string(),
            hint.filter(|s| !s.trim().is_empty())
                .unwrap_or("Your recent emotional rhythm has a helpful update to review.")
                .to_string(),
            "moodvoice://history".to_string(),
        ),
        NotificationCategory::WeeklySummary => (
            "Weekly Reflection".to_string(),
            hint.filter(|s| !s.trim().is_empty())
                .unwrap_or("Your weekly emotional summary is ready.")
                .to_string(),
            "moodvoice://history".to_string(),
        ),
        NotificationCategory::CrisisCheckIn => (
            "Gentle Check-In".to_string(),
            hint.filter(|s| !s.trim().is_empty())
                .unwrap_or("Checking in gently — are you okay right now? Support is one tap away.")
                .to_string(),
            "moodvoice://crisis".to_string(),
        ),
    }
}

/// Builds a strictly privacy-safe Home Screen Widget payload (Stories 6.7 & 6.8).
/// Contains ONLY Readiness Score (1-10), timestamp, baseline direction, and deep links —
/// NEVER emotional labels, coach reflections, or user notes!
pub fn build_widget_snapshot(recent_desc: &[CheckInRecord]) -> WidgetSnapshot {
    let now = Utc::now();
    let today = now.date_naive();

    let Some(latest) = recent_desc.first() else {
        return WidgetSnapshot {
            has_check_in_today: false,
            readiness_score: None,
            baseline_status: "building".to_string(),
            baseline_average: None,
            last_check_in_iso: None,
            deep_link_dashboard: "moodvoice://dashboard".to_string(),
            deep_link_check_in: "moodvoice://check-in".to_string(),
            updated_at: now,
        };
    };

    let has_today = latest.timestamp.date_naive() == today;
    let baseline = calculate_baseline(latest.readiness_score, recent_desc);
    let baseline_status = match baseline.delta {
        None => "building",
        Some(d) if d >= 0.5 => "above",
        Some(d) if d <= -0.5 => "below",
        Some(_) => "at",
    }
    .to_string();

    WidgetSnapshot {
        has_check_in_today: has_today,
        readiness_score: Some(latest.readiness_score),
        baseline_status,
        baseline_average: baseline.baseline_average,
        last_check_in_iso: Some(latest.timestamp.to_rfc3339()),
        deep_link_dashboard: "moodvoice://dashboard".to_string(),
        deep_link_check_in: "moodvoice://check-in".to_string(),
        updated_at: now,
    }
}

/// Atomically writes `widget_snapshot.json` for iOS WidgetKit App Group / Android Glance SharedPrefs (NFR3 < 5s).
pub fn write_widget_snapshot_file(path: &Path, snapshot: &WidgetSnapshot) -> Result<(), AppError> {
    if let Some(parent) = path.parent()
        && !parent.as_os_str().is_empty()
    {
        std::fs::create_dir_all(parent)
            .map_err(|e| AppError::Storage(format!("Failed to create widget dir: {e}")))?;
    }
    let tmp = path.with_extension("json.tmp");
    let json = serde_json::to_string_pretty(snapshot)
        .map_err(|e| AppError::Storage(format!("Failed to encode widget snapshot: {e}")))?;
    std::fs::write(&tmp, json)
        .map_err(|e| AppError::Storage(format!("Failed to write temp widget snapshot: {e}")))?;
    std::fs::rename(&tmp, path)
        .map_err(|e| AppError::Storage(format!("Failed to publish widget snapshot: {e}")))?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use mv_shared::{Emotion, EmotionalIntensity, ProcessingPreference, ToneLevel};
    use uuid::Uuid;

    #[test]
    fn quiet_hours_handles_overnight_and_daytime_ranges() {
        // Overnight 22:00 -> 07:00
        assert!(is_within_quiet_hours(23 * 60 + 30, "22:00", "07:00"));
        assert!(is_within_quiet_hours(6 * 60 + 59, "22:00", "07:00"));
        assert!(!is_within_quiet_hours(7 * 60, "22:00", "07:00"));
        assert!(!is_within_quiet_hours(14 * 60, "22:00", "07:00"));
        // Daytime 12:00 -> 14:00
        assert!(is_within_quiet_hours(13 * 60, "12:00", "14:00"));
        assert!(!is_within_quiet_hours(15 * 60, "12:00", "14:00"));
    }

    #[test]
    fn enforces_daily_cap_dnd_and_crisis_override() {
        let mut settings = NotificationSettings::default();
        // Quiet Coach defaults: morning OFF, crisis ON + override ON
        let morning_off = evaluate_notification(
            &settings,
            NotificationCategory::MorningReminder,
            8,
            0,
            false,
            0,
            None,
        );
        assert!(!morning_off.allowed);

        settings.morning_reminder_enabled = true;
        // Held during overnight quiet hours (23:15)
        let quiet_held = evaluate_notification(
            &settings,
            NotificationCategory::MorningReminder,
            23,
            15,
            false,
            0,
            None,
        );
        assert!(!quiet_held.allowed);

        // Held by FR56 daily cap (already sent 1 today)
        let capped = evaluate_notification(
            &settings,
            NotificationCategory::MorningReminder,
            9,
            0,
            false,
            1,
            None,
        );
        assert!(!capped.allowed);

        // Story 6.6: Crisis bypasses BOTH quiet hours AND system DND!
        let crisis = evaluate_notification(
            &settings,
            NotificationCategory::CrisisCheckIn,
            23,
            45,
            true,
            1,
            None,
        );
        assert!(crisis.allowed);
        assert!(crisis.bypasses_dnd);
        assert_eq!(crisis.deep_link, "moodvoice://crisis");
    }

    #[test]
    fn widget_snapshot_omits_all_emotional_details_for_home_screen_privacy() {
        let rec = CheckInRecord {
            id: 1,
            client_uuid: Uuid::new_v4(),
            readiness_score: 8,
            emotion_detected: Emotion::Anxious,
            processing_type: ProcessingPreference::Edge,
            duration_ms: 1400,
            timestamp: Utc::now(),
            coach_response: "Sensitive personal reflection".to_string(),
            secondary_emotions: vec![Emotion::Sad],
            intensity: EmotionalIntensity::Strong,
            confidence: 0.9,
            confirmed_emotion: Some(Emotion::Anxious),
            is_confirmed: true,
            was_corrected: false,
            user_notes: Some("Private diary note".to_string()),
            tone_level: ToneLevel::Standard,
        };

        let snap = build_widget_snapshot(&[rec]);
        assert!(snap.has_check_in_today);
        assert_eq!(snap.readiness_score, Some(8));
        let serialized = serde_json::to_string(&snap).expect("serialize snapshot");
        assert!(!serialized.contains("anxious"));
        assert!(!serialized.contains("Sensitive personal reflection"));
        assert!(!serialized.contains("Private diary note"));
    }

    #[test]
    fn evaluates_notifications_in_french() {
        let settings = NotificationSettings::default();
        let eval = evaluate_notification_localized(
            &settings,
            NotificationCategory::CrisisCheckIn,
            23,
            30,
            true,
            1,
            None,
            "fr",
        );
        assert!(eval.allowed);
        assert!(eval.bypasses_dnd);
        assert_eq!(eval.title, "Contrôle bienveillant");
        assert!(eval.reason.contains("priorité alerte de crise"));
    }
}
