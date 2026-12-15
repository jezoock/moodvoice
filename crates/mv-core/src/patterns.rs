use std::collections::HashMap;

use chrono::{Datelike, Timelike, Utc};
use mv_shared::{
    CheckInRecord, Emotion, GuidanceRecommendation, MusicPlaylist, PatternInsight,
    PatternIntelligenceReport, RecoveryPrediction, TriggerCorrelation,
};

const TRIGGER_KEYWORDS: [(&str, &str, &str); 16] = [
    ("sleep", "Sleep quality", "Qualité du sommeil"),
    ("sommeil", "Sleep quality", "Qualité du sommeil"),
    ("tired", "Fatigue / low rest", "Fatigue / manque de repos"),
    ("fatigu", "Fatigue / low rest", "Fatigue / manque de repos"),
    ("work", "Work pressure", "Charge professionnelle"),
    ("travail", "Work pressure", "Charge professionnelle"),
    ("meeting", "Meetings / workload", "Réunions / charge mentale"),
    ("réunion", "Meetings / workload", "Réunions / charge mentale"),
    ("deadline", "Deadlines", "Échéances"),
    ("échéance", "Deadlines", "Échéances"),
    ("family", "Family dynamics", "Dynamique familiale"),
    ("famille", "Family dynamics", "Dynamique familiale"),
    ("walk", "Walking / movement", "Marche / mouvement"),
    ("marche", "Walking / movement", "Marche / mouvement"),
    ("exercise", "Physical exercise", "Activité physique"),
    ("sport", "Physical exercise", "Activité physique"),
];

fn is_fr(locale: &str) -> bool {
    locale.trim().to_ascii_lowercase().starts_with("fr")
}

fn emotion_label_localized(emotion: Emotion, fr: bool) -> &'static str {
    if !fr {
        return emotion.as_str();
    }
    match emotion {
        Emotion::Calm => "calme",
        Emotion::Content => "serein",
        Emotion::Focused => "concentré",
        Emotion::Energized => "énergique",
        Emotion::Mixed => "nuancé",
        Emotion::Tired => "fatigué",
        Emotion::Anxious => "anxieux",
        Emotion::Stressed => "stressé",
        Emotion::Sad => "triste",
        Emotion::Overwhelmed => "submergé",
    }
}

fn weekday_label_localized(day: chrono::Weekday, fr: bool) -> &'static str {
    if fr {
        match day {
            chrono::Weekday::Mon => "Les lundis",
            chrono::Weekday::Tue => "Les mardis",
            chrono::Weekday::Wed => "Les mercredis",
            chrono::Weekday::Thu => "Les jeudis",
            chrono::Weekday::Fri => "Les vendredis",
            chrono::Weekday::Sat => "Les samedis",
            chrono::Weekday::Sun => "Les dimanches",
        }
    } else {
        match day {
            chrono::Weekday::Mon => "Mons",
            chrono::Weekday::Tue => "Tues",
            chrono::Weekday::Wed => "Weds",
            chrono::Weekday::Thu => "Thus",
            chrono::Weekday::Fri => "Fris",
            chrono::Weekday::Sat => "Sats",
            chrono::Weekday::Sun => "Suns",
        }
    }
}

/// Builds a comprehensive Pattern Intelligence & Guidance report from local SQLCipher records
/// covering Stories 3.2 (multi-day patterns), 3.3 (trigger identification), 3.4 (recovery prediction),
/// 3.5 (monthly narrative insights), 3.6 (context-aware recommendations), and 3.7 (music playlists)
/// in English.
pub fn analyze_pattern_intelligence(
    records_desc: &[CheckInRecord],
    period_days: u32,
) -> PatternIntelligenceReport {
    analyze_pattern_intelligence_localized(records_desc, period_days, "en")
}

/// Builds a comprehensive Pattern Intelligence & Guidance report localized in French (`"fr"`) or English (`"en"`).
pub fn analyze_pattern_intelligence_localized(
    records_desc: &[CheckInRecord],
    period_days: u32,
    locale: &str,
) -> PatternIntelligenceReport {
    let fr = is_fr(locale);
    let clamped_days = period_days.clamp(1, 90);
    let count = records_desc.len() as u32;

    if records_desc.is_empty() {
        return PatternIntelligenceReport {
            period_days: clamped_days,
            check_in_count: 0,
            average_readiness: None,
            dominant_emotion: None,
            trend_direction: "insufficient_data".to_string(),
            patterns: vec![],
            triggers: vec![],
            recovery: RecoveryPrediction {
                is_dipping: false,
                expected_recovery_days: None,
                confidence: 0.0,
                guidance: if fr {
                    "Enregistrez quelques check-ins vocaux quotidiens pour permettre à MoodVoice d'apprendre votre rythme personnel et votre vitesse de récupération.".to_string()
                } else {
                    "Record a few daily voice check-ins so MoodVoice can learn your personal rhythm and recovery pace.".to_string()
                },
            },
            monthly_narrative: if fr {
                "Aucun check-in pour le moment sur cette période. Vos premiers check-ins vocaux débloqueront des tendances multi-jours et des prédictions de récupération personnalisées.".to_string()
            } else {
                "No check-ins yet for this period. Your first few voice check-ins will unlock personalized multi-day trends and recovery patterns.".to_string()
            },
            recommendations: build_recommendations(Emotion::Calm, 7, false, fr),
            playlists: build_playlists(Emotion::Calm, 7, fr),
            generated_at: Utc::now(),
        };
    }

    let avg = records_desc
        .iter()
        .map(|r| f64::from(r.readiness_score))
        .sum::<f64>()
        / records_desc.len() as f64;
    let rounded_avg = (avg * 10.0).round() / 10.0;

    let mut emotion_counts: HashMap<Emotion, usize> = HashMap::new();
    for r in records_desc {
        let emo = r.confirmed_emotion.unwrap_or(r.emotion_detected);
        *emotion_counts.entry(emo).or_insert(0) += 1;
    }
    let dominant_emotion = emotion_counts
        .into_iter()
        .max_by_key(|(_, c)| *c)
        .map(|(emo, _)| emo);

    let trend_direction = compute_trend(records_desc);
    let patterns = detect_multi_day_patterns(records_desc, rounded_avg, clamped_days, fr);
    let triggers = identify_triggers(records_desc, avg, fr);
    let recovery = predict_recovery(records_desc, avg, fr);
    let monthly_narrative = build_monthly_narrative(
        records_desc,
        rounded_avg,
        dominant_emotion,
        &trend_direction,
        clamped_days,
        fr,
    );

    let latest = &records_desc[0];
    let latest_emotion = latest.confirmed_emotion.unwrap_or(latest.emotion_detected);
    let recommendations =
        build_recommendations(latest_emotion, latest.readiness_score, recovery.is_dipping, fr);
    let playlists = build_playlists(latest_emotion, latest.readiness_score, fr);

    PatternIntelligenceReport {
        period_days: clamped_days,
        check_in_count: count,
        average_readiness: Some(rounded_avg),
        dominant_emotion,
        trend_direction,
        patterns,
        triggers,
        recovery,
        monthly_narrative,
        recommendations,
        playlists,
        generated_at: Utc::now(),
    }
}

fn compute_trend(records_desc: &[CheckInRecord]) -> String {
    if records_desc.len() < 4 {
        return "steady".to_string();
    }
    let mid = records_desc.len() / 2;
    let recent_avg = records_desc[..mid]
        .iter()
        .map(|r| f64::from(r.readiness_score))
        .sum::<f64>()
        / mid as f64;
    let earlier_avg = records_desc[mid..]
        .iter()
        .map(|r| f64::from(r.readiness_score))
        .sum::<f64>()
        / (records_desc.len() - mid) as f64;

    if recent_avg - earlier_avg >= 0.5 {
        "improving".to_string()
    } else if earlier_avg - recent_avg >= 0.5 {
        "dipping".to_string()
    } else {
        "steady".to_string()
    }
}

/// Story 3.2: Multi-day consecutive streak, dip, and variability detection.
fn detect_multi_day_patterns(
    records_desc: &[CheckInRecord],
    avg: f64,
    period_days: u32,
    fr: bool,
) -> Vec<PatternInsight> {
    let mut insights = Vec::new();

    // 1. Consecutive low-readiness dip detection (<= 4)
    let low_streak = records_desc
        .iter()
        .take_while(|r| r.readiness_score <= 4)
        .count();
    if low_streak >= 2 {
        insights.push(PatternInsight {
            kind: "consecutive_dip".to_string(),
            title: if fr {
                format!("{low_streak} check-ins consécutifs à énergie basse")
            } else {
                format!("{low_streak} consecutive lower-energy check-ins")
            },
            narrative: if fr {
                format!(
                    "Vos {low_streak} derniers check-ins sont à 4/10 ou moins. Cela ressemble à une baisse prolongée — alléger votre rythme et privilégier une récupération douce aide."
                )
            } else {
                format!(
                    "Your last {low_streak} check-ins have been at or below 4/10. This looks like a sustained dip — pacing your workload and leaning on gentle recovery helps."
                )
            },
            confidence: (0.65 + (low_streak.min(5) as f64) * 0.06).min(0.95),
            timeframe_days: period_days,
        });
    }

    // 2. Consecutive high-readiness momentum (>= 7)
    let high_streak = records_desc
        .iter()
        .take_while(|r| r.readiness_score >= 7)
        .count();
    if high_streak >= 3 {
        insights.push(PatternInsight {
            kind: "steady_momentum".to_string(),
            title: if fr {
                format!("Élan stable sur {high_streak} check-ins")
            } else {
                format!("{high_streak}-check-in steady momentum")
            },
            narrative: if fr {
                format!(
                    "Vous avez maintenu un score de disponibilité d'au moins 7/10 sur vos {high_streak} derniers check-ins. Observez les habitudes qui soutiennent cette base."
                )
            } else {
                format!(
                    "You have maintained a readiness score of 7/10 or higher across your last {high_streak} check-ins. Notice what habits are supporting this baseline."
                )
            },
            confidence: (0.7 + (high_streak.min(5) as f64) * 0.05).min(0.95),
            timeframe_days: period_days,
        });
    }

    // 3. Emotional stability / variability check across window
    if records_desc.len() >= 3 {
        let min_s = records_desc.iter().map(|r| r.readiness_score).min().unwrap_or(5);
        let max_s = records_desc.iter().map(|r| r.readiness_score).max().unwrap_or(5);
        let spread = max_s.saturating_sub(min_s);
        if spread >= 5 {
            insights.push(PatternInsight {
                kind: "high_variability".to_string(),
                title: if fr {
                    "Fortes variations émotionnelles observées".to_string()
                } else {
                    "Wide emotional swings observed".to_string()
                },
                narrative: if fr {
                    format!(
                        "Votre disponibilité a varié de {min_s}/10 à {max_s}/10 (moyenne {avg}/10). Relire vos notes autour des pics et des creux peut révéler vos principales sources de fatigue."
                    )
                } else {
                    format!(
                        "Your readiness ranged from {min_s}/10 to {max_s}/10 (average {avg}/10). Checking notes around peak and trough moments can reveal key energy drains."
                    )
                },
                confidence: 0.78,
                timeframe_days: period_days,
            });
        } else {
            insights.push(PatternInsight {
                kind: "consistent_baseline".to_string(),
                title: if fr {
                    "Rythme émotionnel régulier".to_string()
                } else {
                    "Consistent emotional rhythm".to_string()
                },
                narrative: if fr {
                    format!(
                        "Votre disponibilité est restée dans une plage stable de {min_s}–{max_s}/10 autour de votre moyenne de {avg}/10."
                    )
                } else {
                    format!(
                        "Your readiness stayed within a steady {min_s}–{max_s}/10 band around your {avg}/10 average."
                    )
                },
                confidence: 0.82,
                timeframe_days: period_days,
            });
        }
    }

    insights
}

/// Story 3.3: Identifies time-of-day, day-of-week, and user-note keyword triggers.
fn identify_triggers(
    records_desc: &[CheckInRecord],
    overall_avg: f64,
    fr: bool,
) -> Vec<TriggerCorrelation> {
    let mut triggers = Vec::new();

    // Time-of-day buckets
    let mut tod: HashMap<&'static str, Vec<f64>> = HashMap::new();
    for r in records_desc {
        let hour = r.timestamp.hour();
        let bucket = if fr {
            match hour {
                5..=11 => "Check-ins du matin",
                12..=17 => "Check-ins de l'après-midi",
                _ => "Check-ins du soir",
            }
        } else {
            match hour {
                5..=11 => "Morning check-ins",
                12..=17 => "Afternoon check-ins",
                _ => "Evening / late check-ins",
            }
        };
        tod.entry(bucket).or_default().push(f64::from(r.readiness_score));
    }
    for (label, scores) in tod {
        if scores.len() >= 2 {
            let bucket_avg = scores.iter().sum::<f64>() / scores.len() as f64;
            let delta = ((bucket_avg - overall_avg) * 10.0).round() / 10.0;
            if delta.abs() >= 0.4 {
                let desc = if fr {
                    if delta < 0.0 {
                        format!(
                            "{label} se situent en moyenne à {abs:.1} point(s) sous votre référence habituelle.",
                            abs = delta.abs()
                        )
                    } else {
                        format!(
                            "{label} se situent en moyenne à {delta:.1} point(s) au-dessus de votre référence habituelle."
                        )
                    }
                } else if delta < 0.0 {
                    format!(
                        "{label} tend to score {abs:.1} points below your usual baseline.",
                        abs = delta.abs()
                    )
                } else {
                    format!("{label} tend to score {delta:.1} points above your usual baseline.")
                };
                triggers.push(TriggerCorrelation {
                    trigger_label: label.to_string(),
                    occurrences: scores.len() as u32,
                    avg_readiness: (bucket_avg * 10.0).round() / 10.0,
                    impact_delta: delta,
                    description: desc,
                });
            }
        }
    }

    // Weekday correlation
    let mut weekdays: HashMap<&'static str, Vec<f64>> = HashMap::new();
    for r in records_desc {
        let day = weekday_label_localized(r.timestamp.weekday(), fr);
        weekdays
            .entry(day)
            .or_default()
            .push(f64::from(r.readiness_score));
    }
    for (day, scores) in weekdays {
        if scores.len() >= 2 {
            let day_avg = scores.iter().sum::<f64>() / scores.len() as f64;
            let delta = ((day_avg - overall_avg) * 10.0).round() / 10.0;
            if delta.abs() >= 0.8 {
                triggers.push(TriggerCorrelation {
                    trigger_label: day.to_string(),
                    occurrences: scores.len() as u32,
                    avg_readiness: (day_avg * 10.0).round() / 10.0,
                    impact_delta: delta,
                    description: if fr {
                        if delta < 0.0 {
                            format!(
                                "{day} affichent une moyenne de {day_avg:.1}/10, sensiblement plus basse que votre rythme global."
                            )
                        } else {
                            format!(
                                "{day} affichent une moyenne de {day_avg:.1}/10, parmi vos meilleures journées."
                            )
                        }
                    } else if delta < 0.0 {
                        format!(
                            "{day} average {day_avg:.1}/10, noticeably lower than your overall rhythm."
                        )
                    } else {
                        format!("{day} average {day_avg:.1}/10, one of your stronger days.")
                    },
                });
            }
        }
    }

    // User notes keyword correlation (deduplicated by label across EN/FR synonyms)
    let mut keyword_groups: HashMap<&'static str, (Vec<&'static str>, Vec<f64>)> = HashMap::new();
    for (kw, label_en, label_fr) in TRIGGER_KEYWORDS {
        let label = if fr { label_fr } else { label_en };
        let entry = keyword_groups.entry(label).or_default();
        entry.0.push(kw);
    }
    for (label, (keywords, _)) in keyword_groups {
        let mut matched_kw: Option<&str> = None;
        let matched: Vec<f64> = records_desc
            .iter()
            .filter(|r| {
                r.user_notes.as_deref().is_some_and(|n| {
                    let lower = n.to_lowercase();
                    keywords.iter().any(|kw| {
                        if lower.contains(kw) {
                            if matched_kw.is_none() {
                                matched_kw = Some(*kw);
                            }
                            true
                        } else {
                            false
                        }
                    })
                })
            })
            .map(|r| f64::from(r.readiness_score))
            .collect();
        if !matched.is_empty() {
            let kw_avg = matched.iter().sum::<f64>() / matched.len() as f64;
            let delta = ((kw_avg - overall_avg) * 10.0).round() / 10.0;
            let sample_kw = matched_kw.unwrap_or(keywords[0]);
            triggers.push(TriggerCorrelation {
                trigger_label: label.to_string(),
                occurrences: matched.len() as u32,
                avg_readiness: (kw_avg * 10.0).round() / 10.0,
                impact_delta: delta,
                description: if fr {
                    format!(
                        "Les notes mentionnant « {sample_kw} » correspondent à une disponibilité moyenne de {kw_avg:.1}/10."
                    )
                } else {
                    format!(
                        "Notes mentioning \"{sample_kw}\" align with an average readiness of {kw_avg:.1}/10."
                    )
                },
            });
        }
    }

    triggers.sort_by(|a, b| b.impact_delta.abs().total_cmp(&a.impact_delta.abs()));
    triggers.truncate(5);
    triggers
}

/// Story 3.4: Estimates personal recovery horizon from historical dip-to-baseline rebounds.
fn predict_recovery(
    records_desc: &[CheckInRecord],
    overall_avg: f64,
    fr: bool,
) -> RecoveryPrediction {
    let latest_score = records_desc[0].readiness_score;
    let is_dipping = f64::from(latest_score) <= (overall_avg - 1.0).min(5.0) || latest_score <= 4;

    if !is_dipping {
        return RecoveryPrediction {
            is_dipping: false,
            expected_recovery_days: None,
            confidence: 0.8,
            guidance: if fr {
                "Vous évoluez proche ou au-dessus de votre niveau habituel aujourd'hui — aucune phase de récupération nécessaire.".to_string()
            } else {
                "You are operating near or above your normal baseline today — no recovery window needed.".to_string()
            },
        };
    }

    // Inspect chronological history (oldest -> newest) for past dip -> rebound intervals
    let chronological: Vec<&CheckInRecord> = records_desc.iter().rev().collect();
    let mut rebound_lengths: Vec<u32> = Vec::new();
    let mut dip_start_idx: Option<usize> = None;

    for (idx, rec) in chronological.iter().enumerate() {
        if rec.readiness_score <= 4 {
            if dip_start_idx.is_none() {
                dip_start_idx = Some(idx);
            }
        } else if rec.readiness_score >= 6
            && let Some(start) = dip_start_idx.take()
        {
            let hours = (rec.timestamp - chronological[start].timestamp)
                .num_hours()
                .max(0) as f64;
            let days_elapsed = (hours / 24.0).round().max(1.0) as u32;
            rebound_lengths.push(days_elapsed);
        }
    }

    let (expected_days, confidence) = if rebound_lengths.is_empty() {
        (2, 0.55)
    } else {
        let sum: u32 = rebound_lengths.iter().sum();
        let avg_days = ((sum as f64) / (rebound_lengths.len() as f64)).round().max(1.0) as u32;
        let conf = (0.65 + (rebound_lengths.len().min(4) as f64) * 0.07).min(0.92);
        (avg_days, conf)
    };

    RecoveryPrediction {
        is_dipping: true,
        expected_recovery_days: Some(expected_days),
        confidence,
        guidance: if fr {
            format!(
                "D'après votre historique émotionnel, une baisse comme celle d'aujourd'hui remonte généralement en environ {expected_days} jour(s) avec du repos léger et moins de pression."
            )
        } else {
            format!(
                "Based on your emotional history, dips like today typically rebound in about {expected_days} day(s) when paired with light rest and reduced pressure."
            )
        },
    }
}

/// Story 3.5: Narrative monthly/period insight summary in Quiet Coach voice.
fn build_monthly_narrative(
    records_desc: &[CheckInRecord],
    avg: f64,
    dominant: Option<Emotion>,
    trend: &str,
    period_days: u32,
    fr: bool,
) -> String {
    let count = records_desc.len();
    if fr {
        let dom_label = dominant.map_or("équilibré", |e| emotion_label_localized(e, true));
        let trend_phrase = match trend {
            "improving" => "en progression progressive",
            "dipping" => "en légère baisse vers une énergie plus calme",
            _ => "stable",
        };
        return format!(
            "Sur {count} check-in(s) au cours des {period_days} derniers jours, votre disponibilité moyenne est de {avg}/10 avec « {dom_label} » comme émotion dominante. Votre trajectoire récente est {trend_phrase}."
        );
    }

    let dom_label = dominant.map_or("balanced", |e| e.as_str());
    let trend_phrase = match trend {
        "improving" => "gradually moving upward",
        "dipping" => "showing a gentle dip toward lower energy",
        _ => "holding steady",
    };

    format!(
        "Across {count} check-in(s) over the past {period_days} days, your readiness averaged {avg}/10 with \"{dom_label}\" appearing most often. Your recent trajectory is {trend_phrase}."
    )
}

/// Story 3.6: Context-aware actionable recommendations matched to current emotion & readiness.
fn build_recommendations(
    emotion: Emotion,
    readiness: u8,
    is_dipping: bool,
    fr: bool,
) -> Vec<GuidanceRecommendation> {
    let mut list = Vec::new();

    if readiness <= 4 || matches!(emotion, Emotion::Anxious | Emotion::Stressed | Emotion::Overwhelmed) {
        list.push(GuidanceRecommendation {
            id: "breathing-478".to_string(),
            category: "grounding".to_string(),
            title: if fr {
                "Respiration apaisante de 2 minutes".to_string()
            } else {
                "2-Minute Calming Breathing".to_string()
            },
            description: if fr {
                "Des expirations lentes 4-7-8 ou cohérence cardiaque 4-6 apaisent rapidement la tension nerveuse.".to_string()
            } else {
                "Slow 4-7-8 or coherent 4-6 exhalations help down-regulate nervous system tension immediately.".to_string()
            },
            action_label: if fr {
                "Ouvrir le guide respiratoire".to_string()
            } else {
                "Open Breathing Pacer".to_string()
            },
            action_route: Some("/history#breathing".to_string()),
            external_uri: None,
        });
    }

    if readiness <= 3 || matches!(emotion, Emotion::Sad | Emotion::Overwhelmed) {
        list.push(GuidanceRecommendation {
            id: "reach-out-circle".to_string(),
            category: "connection".to_string(),
            title: if fr {
                "Contacter votre Cercle de confiance".to_string()
            } else {
                "Check In With Your Trusted Circle".to_string()
            },
            description: if fr {
                "Envoyer un court message à une personne de confiance allège la charge émotionnelle sans exiger une longue conversation.".to_string()
            } else {
                "Sending a short message to someone you trust lowers emotional load without needing a long conversation.".to_string()
            },
            action_label: if fr {
                "Ouvrir l'espace soutien".to_string()
            } else {
                "Open Support Hub".to_string()
            },
            action_route: Some("/crisis".to_string()),
            external_uri: None,
        });
    }

    if is_dipping || matches!(emotion, Emotion::Tired | Emotion::Mixed) {
        list.push(GuidanceRecommendation {
            id: "reduce-load".to_string(),
            category: "recovery".to_string(),
            title: if fr {
                "Alléger une tâche aujourd'hui".to_string()
            } else {
                "Lighten One Item Today".to_string()
            },
            description: if fr {
                "Reportez une tâche non essentielle et accordez-vous 10 minutes de marche ou d'étirement sans écran.".to_string()
            } else {
                "Pick one non-essential task to defer and take a 10-minute screen-free walk or stretch.".to_string()
            },
            action_label: if fr {
                "Faire un check-in de suivi".to_string()
            } else {
                "Log Follow-Up Check-In".to_string()
            },
            action_route: Some("/check-in".to_string()),
            external_uri: None,
        });
    }

    if readiness >= 7 {
        list.push(GuidanceRecommendation {
            id: "deep-focus".to_string(),
            category: "momentum".to_string(),
            title: if fr {
                "Protéger un bloc de concentration".to_string()
            } else {
                "Protect a Deep-Focus Block".to_string()
            },
            description: if fr {
                "Votre disponibilité est élevée aujourd'hui. Utilisez cette clarté pour une tâche importante avant de traiter les messages réactifs.".to_string()
            } else {
                "Your readiness is strong today. Use this clarity for one meaningful task before reactive inbox work.".to_string()
            },
            action_label: if fr {
                "Voir les tendances".to_string()
            } else {
                "View Trends".to_string()
            },
            action_route: Some("/history".to_string()),
            external_uri: None,
        });
    }

    if list.len() < 2 {
        list.push(GuidanceRecommendation {
            id: "breathing-coherent".to_string(),
            category: "grounding".to_string(),
            title: if fr {
                "Se recentrer avec la cohérence respiratoire".to_string()
            } else {
                "Reset With Coherent Breathing".to_string()
            },
            description: if fr {
                "Quatre cycles doux d'inspiration 4 s / expiration 6 s maintiennent votre équilibre.".to_string()
            } else {
                "Four gentle cycles of 4s inhale / 6s exhale keep your baseline anchored.".to_string()
            },
            action_label: if fr {
                "Démarrer la respiration".to_string()
            } else {
                "Start Breathing".to_string()
            },
            action_route: Some("/history#breathing".to_string()),
            external_uri: None,
        });
    }

    list
}

/// Story 3.7: Curated Spotify & Apple Music playlists opened via native launcher (`openExternalUri`).
fn build_playlists(emotion: Emotion, readiness: u8, fr: bool) -> Vec<MusicPlaylist> {
    if readiness <= 4 || matches!(emotion, Emotion::Anxious | Emotion::Stressed | Emotion::Overwhelmed | Emotion::Sad) {
        vec![
            MusicPlaylist {
                id: "spotify-calm-down".to_string(),
                title: if fr { "Calme ambiant profond" } else { "Deep Ambient Calm" }.to_string(),
                mood_target: if fr { "Ancrage & décompression" } else { "Grounding & Decompression" }.to_string(),
                provider: "Spotify".to_string(),
                description: if fr {
                    "Paysages sonores acoustiques et ambiants lents pour relâcher la tension."
                } else {
                    "Slow, beatless acoustic & ambient soundscapes to ease tension."
                }
                .to_string(),
                uri: "https://open.spotify.com/search/ambient%20calm%20piano".to_string(),
            },
            MusicPlaylist {
                id: "apple-quiet-space".to_string(),
                title: if fr { "Piano & calme pur" } else { "Pure Calm & Piano" }.to_string(),
                mood_target: if fr { "Repos en douceur" } else { "Gentle Rest" }.to_string(),
                provider: "Apple Music".to_string(),
                description: if fr {
                    "Piano minimaliste doux sélectionné pour une décompression tranquille."
                } else {
                    "Soft minimal piano curated for quiet decompression."
                }
                .to_string(),
                uri: "https://music.apple.com/search?term=pure%20calm%20piano".to_string(),
            },
        ]
    } else if readiness >= 7 {
        vec![
            MusicPlaylist {
                id: "spotify-deep-focus".to_string(),
                title: if fr { "Flux de concentration profonde" } else { "Deep Focus Flow" }.to_string(),
                mood_target: if fr { "Concentration claire" } else { "Clear Concentration" }.to_string(),
                provider: "Spotify".to_string(),
                description: if fr {
                    "Post-rock instrumental et lo-fi atmosphérique pour un élan régulier."
                } else {
                    "Instrumental post-rock and atmospheric lo-fi for steady momentum."
                }
                .to_string(),
                uri: "https://open.spotify.com/search/deep%20focus%20instrumental".to_string(),
            },
            MusicPlaylist {
                id: "apple-clarity".to_string(),
                title: if fr { "Clarté acoustique" } else { "Acoustic Clarity" }.to_string(),
                mood_target: if fr { "Énergie soutenue" } else { "Sustained Energy" }.to_string(),
                provider: "Apple Music".to_string(),
                description: if fr {
                    "Instrumentaux acoustiques chaleureux pour accompagner une journée à forte disponibilité."
                } else {
                    "Warm acoustic instrumentals to accompany a high-readiness day."
                }
                .to_string(),
                uri: "https://music.apple.com/search?term=acoustic%20focus".to_string(),
            },
        ]
    } else {
        vec![
            MusicPlaylist {
                id: "spotify-steady".to_string(),
                title: if fr { "Lo-Fi doux d'après-midi" } else { "Steady Afternoon Lo-Fi" }.to_string(),
                mood_target: if fr { "Rythme équilibré" } else { "Balanced Pacing" }.to_string(),
                provider: "Spotify".to_string(),
                description: if fr {
                    "Rythmes lo-fi apaisés pour traverser en douceur une énergie nuancée."
                } else {
                    "Gentle lo-fi grooves for transitioning smoothly through mixed energy."
                }
                .to_string(),
                uri: "https://open.spotify.com/search/calm%20lofi%20beats".to_string(),
            },
            MusicPlaylist {
                id: "apple-restore".to_string(),
                title: if fr { "Pause acoustique" } else { "Acoustic Reset" }.to_string(),
                mood_target: if fr { "Récupération douce" } else { "Soft Restoration" }.to_string(),
                provider: "Apple Music".to_string(),
                description: if fr {
                    "Guitare chaleureuse et sons naturels pour une respiration en milieu de journée."
                } else {
                    "Warm guitar & nature textures for an afternoon breather."
                }
                .to_string(),
                uri: "https://music.apple.com/search?term=acoustic%20chill".to_string(),
            },
        ]
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use chrono::Duration;
    use mv_shared::{EmotionalIntensity, ProcessingPreference, ToneLevel};
    use uuid::Uuid;

    fn sample_record(days_ago: i64, score: u8, emotion: Emotion, notes: Option<&str>) -> CheckInRecord {
        CheckInRecord {
            id: days_ago + 1,
            client_uuid: Uuid::new_v4(),
            readiness_score: score,
            emotion_detected: emotion,
            processing_type: ProcessingPreference::Edge,
            duration_ms: 1500,
            timestamp: Utc::now() - Duration::days(days_ago),
            coach_response: "I'm hearing you.".to_string(),
            secondary_emotions: vec![],
            intensity: EmotionalIntensity::Moderate,
            confidence: 0.8,
            confirmed_emotion: Some(emotion),
            is_confirmed: true,
            was_corrected: false,
            user_notes: notes.map(str::to_string),
            tone_level: ToneLevel::from_readiness_score(score),
        }
    }

    #[test]
    fn detects_consecutive_dip_triggers_and_recovery_horizon() {
        // Newest -> oldest: currently dipping (3, 3), previously dipped 5 days ago and rebounded in 2 days!
        let records = vec![
            sample_record(0, 3, Emotion::Stressed, Some("Tight work deadline today")),
            sample_record(1, 3, Emotion::Anxious, Some("Poor sleep before work")),
            sample_record(3, 8, Emotion::Calm, Some("Long walk outside")),
            sample_record(5, 3, Emotion::Tired, Some("Late work meeting")),
        ];

        let report = analyze_pattern_intelligence(&records, 30);
        assert_eq!(report.check_in_count, 4);
        assert!(report.patterns.iter().any(|p| p.kind == "consecutive_dip"));
        assert!(report.triggers.iter().any(|t| t.trigger_label == "Work pressure"));
        assert!(report.recovery.is_dipping);
        assert_eq!(report.recovery.expected_recovery_days, Some(2));
        assert!(!report.recommendations.is_empty());
        assert_eq!(report.playlists.len(), 2);
    }

    #[test]
    fn generates_french_pattern_intelligence_and_triggers() {
        let records = vec![
            sample_record(0, 3, Emotion::Stressed, Some("Grosse charge de travail aujourd'hui")),
            sample_record(1, 3, Emotion::Tired, Some("Mauvais sommeil avant une réunion")),
            sample_record(3, 8, Emotion::Calm, Some("Longue marche dehors")),
        ];

        let report = analyze_pattern_intelligence_localized(&records, 30, "fr");
        assert!(report.monthly_narrative.contains("disponibilité moyenne"));
        assert!(report.triggers.iter().any(|t| t.trigger_label == "Charge professionnelle"));
        assert!(report.recovery.guidance.contains("historique émotionnel"));
        assert!(report.recommendations[0].title.contains("Respiration"));
        assert!(report.playlists[0].title.contains("Calme"));
    }
}
