use mv_shared::CrisisHotline;

/// Always-available offline crisis hotlines (Story 1.7 / Story 4.1 / FR22 / NFR25).
/// Supports France, United States, United Kingdom, and international fallback.
pub fn crisis_hotlines(country_code: Option<&str>) -> Vec<CrisisHotline> {
    let code = country_code.unwrap_or("ALL").to_ascii_uppercase();
    let all = vec![
        CrisisHotline {
            country: "FR".to_string(),
            name: "Numéro national de prévention du suicide".to_string(),
            number: "3114".to_string(),
            description: "Gratuit, confidentiel, accessible 24h/24 et 7j/7 en France.".to_string(),
            is_text_line: false,
            action_uri: "tel:3114".to_string(),
        },
        CrisisHotline {
            country: "FR".to_string(),
            name: "Urgences européennes".to_string(),
            number: "112".to_string(),
            description: "Numéro d'urgence gratuit partout en Europe (24h/24).".to_string(),
            is_text_line: false,
            action_uri: "tel:112".to_string(),
        },
        CrisisHotline {
            country: "FR".to_string(),
            name: "SOS Amitié".to_string(),
            number: "09 72 39 40 50".to_string(),
            description: "Écoute anonyme et bienveillante 24h/24.".to_string(),
            is_text_line: false,
            action_uri: "tel:+33972394050".to_string(),
        },
        CrisisHotline {
            country: "US".to_string(),
            name: "988 Suicide & Crisis Lifeline".to_string(),
            number: "988".to_string(),
            description: "24/7 free, confidential support for people in distress.".to_string(),
            is_text_line: false,
            action_uri: "tel:988".to_string(),
        },
        CrisisHotline {
            country: "US".to_string(),
            name: "Crisis Text Line".to_string(),
            number: "741741".to_string(),
            description: "Text HOME to connect with a trained crisis counselor.".to_string(),
            is_text_line: true,
            action_uri: "sms:741741?body=HOME".to_string(),
        },
        CrisisHotline {
            country: "US".to_string(),
            name: "SAMHSA National Helpline".to_string(),
            number: "1-800-662-4357".to_string(),
            description: "Treatment referral and information service, 24/7.".to_string(),
            is_text_line: false,
            action_uri: "tel:18006624357".to_string(),
        },
        CrisisHotline {
            country: "UK".to_string(),
            name: "Samaritans".to_string(),
            number: "116 123".to_string(),
            description: "Free 24/7 confidential listening support across the UK & Ireland."
                .to_string(),
            is_text_line: false,
            action_uri: "tel:116123".to_string(),
        },
        CrisisHotline {
            country: "INTL".to_string(),
            name: "Find A Helpline (International)".to_string(),
            number: "findahelpline.com".to_string(),
            description: "Free, confidential support in 130+ countries.".to_string(),
            is_text_line: false,
            action_uri: "https://findahelpline.com/".to_string(),
        },
    ];

    if code == "ALL" || code.is_empty() {
        return all;
    }

    let filtered: Vec<CrisisHotline> = all
        .iter()
        .filter(|h| h.country == code || h.country == "INTL")
        .cloned()
        .collect();
    if filtered.len() <= 1 { all } else { filtered }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn returns_france_and_us_hotlines_offline() {
        let fr = crisis_hotlines(Some("FR"));
        assert!(fr.iter().any(|h| h.number == "3114"));
        let us = crisis_hotlines(Some("US"));
        assert!(us.iter().any(|h| h.number == "988"));
        assert!(us.iter().any(|h| h.is_text_line && h.number == "741741"));
    }
}
