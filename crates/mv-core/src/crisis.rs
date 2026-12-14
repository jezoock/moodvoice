use mv_shared::{
    CheckInRecord, CrisisAssessment, CrisisSeverity, Emotion, ProfessionalResource, ToneLevel,
    TonePreference, TrustedContact,
};

const DISTRESS_KEYWORDS: [&str; 8] = [
    "hopeless",
    "can't go on",
    "give up",
    "hurt myself",
    "suicid",
    "worthless",
    "panic attack",
    "crisis",
];

/// Evaluates recent check-ins and user notes for crisis indicators (Stories 4.3, 4.4, 4.5, 4.8).
/// Safety guarantee: Crisis escalation ALWAYS overrides non-clinical tone preferences.
pub fn assess_crisis_state(
    recent_desc: &[CheckInRecord],
    contacts: &[TrustedContact],
    tone_preference: TonePreference,
    post_crisis_follow_up_due: bool,
) -> CrisisAssessment {
    let mut reasons = Vec::new();
    let mut severity = CrisisSeverity::None;

    if let Some(latest) = recent_desc.first() {
        let emo = latest.confirmed_emotion.unwrap_or(latest.emotion_detected);

        // Critical: readiness 1 or distress keyword in user notes
        if latest.readiness_score <= 1 {
            severity = CrisisSeverity::Critical;
            reasons.push("Latest readiness score is at minimum (1/10).".to_string());
        } else if latest.readiness_score <= 2 {
            severity = max_severity(severity, CrisisSeverity::High);
            reasons.push("Latest readiness score indicates very high emotional strain (2/10).".to_string());
        } else if latest.readiness_score <= 3 {
            severity = max_severity(severity, CrisisSeverity::Elevated);
            reasons.push("Latest readiness score is low (3/10).".to_string());
        }

        if matches!(emo, Emotion::Overwhelmed | Emotion::Sad) && latest.confidence >= 0.72 {
            severity = max_severity(severity, CrisisSeverity::High);
            reasons.push(format!(
                "Strong {} signal detected ({:.0}% confidence).",
                emo.as_str(),
                latest.confidence * 100.0
            ));
        }

        if let Some(ref note) = latest.user_notes {
            let lower = note.to_lowercase();
            if DISTRESS_KEYWORDS.iter().any(|kw| lower.contains(kw)) {
                severity = CrisisSeverity::Critical;
                reasons.push("Personal note contains acute distress language.".to_string());
            }
        }
    }

    // Multi-check-in sustained strain: 3+ consecutive scores <= 3
    let consecutive_low = recent_desc
        .iter()
        .take_while(|r| r.readiness_score <= 3)
        .count();
    if consecutive_low >= 3 {
        severity = max_severity(severity, CrisisSeverity::High);
        reasons.push(format!(
            "{consecutive_low} consecutive check-ins at or below 3/10."
        ));
    }

    // Story 4.4: Tone Escalation System (crisis safety overrides user preference)
    let base_tone = recent_desc
        .first()
        .map_or(ToneLevel::Standard, |c| c.tone_level);

    let recommended_tone = match severity {
        CrisisSeverity::Critical | CrisisSeverity::High => ToneLevel::Clinical,
        CrisisSeverity::Elevated => match tone_preference {
            TonePreference::Clinical => ToneLevel::Clinical,
            _ => ToneLevel::Neutral,
        },
        CrisisSeverity::None => match tone_preference {
            TonePreference::Auto => base_tone,
            TonePreference::Standard => ToneLevel::Standard,
            TonePreference::Neutral => ToneLevel::Neutral,
            TonePreference::Clinical => ToneLevel::Clinical,
        },
    };

    // Story 4.5: "I'm Okay" prompt triggers on High or Critical severity
    let triggers_im_okay_prompt = matches!(severity, CrisisSeverity::High | CrisisSeverity::Critical);

    // Count eligible Trusted Circle contacts matching notification tiers
    let notify_eligible_contacts = contacts
        .iter()
        .filter(|c| match severity {
            CrisisSeverity::Critical | CrisisSeverity::High => true,
            CrisisSeverity::Elevated => c.notification_tier != "crisis_only",
            CrisisSeverity::None => false,
        })
        .count() as u32;

    CrisisAssessment {
        severity,
        recommended_tone,
        triggers_im_okay_prompt,
        reasons,
        notify_eligible_contacts,
        post_crisis_follow_up_due,
    }
}

fn max_severity(a: CrisisSeverity, b: CrisisSeverity) -> CrisisSeverity {
    let rank = |s: CrisisSeverity| match s {
        CrisisSeverity::None => 0,
        CrisisSeverity::Elevated => 1,
        CrisisSeverity::High => 2,
        CrisisSeverity::Critical => 3,
    };
    if rank(b) > rank(a) { b } else { a }
}

/// Curated offline-available professional care handoff directory (Story 4.7).
pub fn professional_resources(region: Option<&str>) -> Vec<ProfessionalResource> {
    let all = vec![
        ProfessionalResource {
            name: "Mon Soutien Psy (Assurance Maladie)".to_string(),
            category: "Reimbursed Therapy".to_string(),
            description: "Up to 12 reimbursed psychologist sessions per year across France.".to_string(),
            region: "FR".to_string(),
            uri: "https://monsoutienpsy.ameli.fr/".to_string(),
        },
        ProfessionalResource {
            name: "Psycom — Mental Health Care Guide".to_string(),
            category: "Care Navigation".to_string(),
            description: "Free public guide to local CMP centers, clinics, and support lines in France.".to_string(),
            region: "FR".to_string(),
            uri: "https://www.psycom.org/".to_string(),
        },
        ProfessionalResource {
            name: "Psychology Today Therapist Directory".to_string(),
            category: "Licensed Therapists".to_string(),
            description: "Filter licensed therapists by insurance, specialty, and tele-health.".to_string(),
            region: "US".to_string(),
            uri: "https://www.psychologytoday.com/us/therapists".to_string(),
        },
        ProfessionalResource {
            name: "Open Path Psychotherapy Collective".to_string(),
            category: "Affordable Care".to_string(),
            description: "Reduced-fee in-person and online psychotherapy for individuals & families.".to_string(),
            region: "US".to_string(),
            uri: "https://openpathcollective.org/".to_string(),
        },
        ProfessionalResource {
            name: "NHS Talking Therapies".to_string(),
            category: "Public Therapy".to_string(),
            description: "Free, confidential evidence-based talking therapies in England.".to_string(),
            region: "UK".to_string(),
            uri: "https://www.nhs.uk/mental-health/talking-therapies-medicine-treatments/".to_string(),
        },
        ProfessionalResource {
            name: "Find A Helpline — Global Directory".to_string(),
            category: "International Care".to_string(),
            description: "Verified mental health professionals and free support in 130+ countries.".to_string(),
            region: "INTL".to_string(),
            uri: "https://findahelpline.com/".to_string(),
        },
    ];

    let Some(code) = region else {
        return all;
    };
    let upper = code.trim().to_uppercase();
    if upper.is_empty() || upper == "ALL" {
        return all;
    }
    let filtered: Vec<ProfessionalResource> = all
        .iter()
        .filter(|r| r.region == upper || r.region == "INTL")
        .cloned()
        .collect();
    if filtered.is_empty() { all } else { filtered }
}

#[cfg(test)]
mod tests {
    use super::*;
    use chrono::Utc;
    use mv_shared::{EmotionalIntensity, ProcessingPreference};
    use uuid::Uuid;

    fn make_record(score: u8, emotion: Emotion, notes: Option<&str>) -> CheckInRecord {
        CheckInRecord {
            id: 1,
            client_uuid: Uuid::new_v4(),
            readiness_score: score,
            emotion_detected: emotion,
            processing_type: ProcessingPreference::Edge,
            duration_ms: 1200,
            timestamp: Utc::now(),
            coach_response: "I'm hearing you.".to_string(),
            secondary_emotions: vec![],
            intensity: EmotionalIntensity::Strong,
            confidence: 0.85,
            confirmed_emotion: None,
            is_confirmed: false,
            was_corrected: false,
            user_notes: notes.map(str::to_string),
            tone_level: ToneLevel::from_readiness_score(score),
        }
    }

    #[test]
    fn escalates_to_clinical_and_triggers_im_okay_even_when_user_prefers_standard() {
        let contacts = vec![TrustedContact {
            id: Uuid::new_v4(),
            name: "Claire".to_string(),
            phone: "+33600000001".to_string(),
            relationship: "Sister".to_string(),
            notification_tier: "crisis_only".to_string(),
        }];

        let rec = make_record(2, Emotion::Overwhelmed, None);
        let res = assess_crisis_state(&[rec], &contacts, TonePreference::Standard, false);
        assert_eq!(res.severity, CrisisSeverity::High);
        assert_eq!(res.recommended_tone, ToneLevel::Clinical);
        assert!(res.triggers_im_okay_prompt);
        assert_eq!(res.notify_eligible_contacts, 1);

        let critical_rec = make_record(5, Emotion::Mixed, Some("Feeling hopeless today"));
        let crit = assess_crisis_state(&[critical_rec], &contacts, TonePreference::Standard, true);
        assert_eq!(crit.severity, CrisisSeverity::Critical);
        assert_eq!(crit.recommended_tone, ToneLevel::Clinical);
        assert!(crit.post_crisis_follow_up_due);
    }

    #[test]
    fn honors_user_tone_preference_when_no_crisis_present() {
        let rec = make_record(8, Emotion::Calm, None);
        let res = assess_crisis_state(&[rec], &[], TonePreference::Neutral, false);
        assert_eq!(res.severity, CrisisSeverity::None);
        assert_eq!(res.recommended_tone, ToneLevel::Neutral);
        assert!(!res.triggers_im_okay_prompt);
    }
}
