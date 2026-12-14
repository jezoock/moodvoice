-- MoodVoice Cloud Schema (Phase 3: Auth JWT, BIPA Consent Audit Trail, Cross-Device Sync)

CREATE TABLE IF NOT EXISTS cloud_users (
    id UUID PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
    token_hash TEXT PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES cloud_users(id) ON DELETE CASCADE,
    device_name TEXT NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id ON refresh_tokens(user_id);

-- Immutable BIPA / GDPR consent audit log (FR33, FR34, NFR43)
CREATE TABLE IF NOT EXISTS consent_audit_log (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES cloud_users(id) ON DELETE CASCADE,
    processing_preference TEXT NOT NULL,
    granted_at TIMESTAMPTZ NOT NULL,
    version INTEGER NOT NULL DEFAULT 1,
    device_id TEXT NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_consent_audit_user_time ON consent_audit_log(user_id, granted_at DESC);

-- Append-only cross-device check-ins deduplicated by client_uuid (Story 7.6)
CREATE TABLE IF NOT EXISTS cloud_check_ins (
    client_uuid UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES cloud_users(id) ON DELETE CASCADE,
    readiness_score SMALLINT NOT NULL,
    emotion_detected TEXT NOT NULL,
    processing_type TEXT NOT NULL,
    duration_ms INTEGER NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL,
    coach_response TEXT NOT NULL,
    secondary_emotions JSONB NOT NULL DEFAULT '[]'::jsonb,
    intensity TEXT NOT NULL,
    confidence DOUBLE PRECISION NOT NULL,
    confirmed_emotion TEXT,
    is_confirmed BOOLEAN NOT NULL DEFAULT FALSE,
    was_corrected BOOLEAN NOT NULL DEFAULT FALSE,
    user_notes TEXT,
    tone_level TEXT NOT NULL,
    synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cloud_check_ins_user_time ON cloud_check_ins(user_id, recorded_at DESC);

-- Server-wins user preferences keyed by latest updated_at timestamp (Story 7.6)
CREATE TABLE IF NOT EXISTS user_preferences (
    user_id UUID PRIMARY KEY REFERENCES cloud_users(id) ON DELETE CASCADE,
    processing_preference TEXT,
    research_opted_in BOOLEAN,
    updated_at TIMESTAMPTZ NOT NULL
);
