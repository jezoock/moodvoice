-- MoodVoice Cloud Schema Migration 0002: Remote Push Tokens (APNs / FCM / Critical Alerts, NFR37)

CREATE TABLE IF NOT EXISTS device_push_tokens (
    user_id UUID NOT NULL REFERENCES cloud_users(id) ON DELETE CASCADE,
    device_id TEXT NOT NULL,
    platform TEXT NOT NULL,
    token TEXT NOT NULL,
    critical_alerts_granted BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, device_id)
);
