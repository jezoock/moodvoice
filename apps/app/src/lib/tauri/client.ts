import { invoke } from '@tauri-apps/api/core';
import { openUrl } from '@tauri-apps/plugin-opener';

export type ToneLevel = 'standard' | 'neutral' | 'clinical';
export type ProcessingPreference = 'edge' | 'cloud';
export type Emotion =
  | 'calm'
  | 'content'
  | 'focused'
  | 'energized'
  | 'mixed'
  | 'tired'
  | 'anxious'
  | 'stressed'
  | 'sad'
  | 'overwhelmed';

export const ALL_EMOTIONS: Emotion[] = [
  'calm',
  'content',
  'focused',
  'energized',
  'mixed',
  'tired',
  'anxious',
  'stressed',
  'sad',
  'overwhelmed',
];

export interface CheckInRecord {
  id: number;
  clientUuid: string;
  readinessScore: number;
  emotionDetected: Emotion;
  processingType: ProcessingPreference;
  durationMs: number;
  timestamp: string;
  coachResponse: string;
  secondaryEmotions: Emotion[];
  intensity: 'mild' | 'moderate' | 'strong';
  confidence: number;
  confirmedEmotion: Emotion | null;
  isConfirmed: boolean;
  wasCorrected: boolean;
  userNotes: string | null;
  toneLevel: ToneLevel;
}

export interface SyncStatus {
  isOnline: boolean;
  isSignedIn: boolean;
  cloudEmail: string | null;
  cloudApiUrl: string;
  pendingCount: number;
  lastSyncedAt: string | null;
  lastError: string | null;
}

export interface CachedPatternSummary {
  periodDays: number;
  checkInCount: number;
  averageReadiness: number | null;
  dominantEmotion: Emotion | null;
  trendDirection: 'improving' | 'steady' | 'dipping' | 'insufficient_data' | string;
  note: string;
  generatedAt: string;
}

export interface BaselineComparison {
  currentScore: number;
  baselineAverage: number | null;
  delta: number | null;
  sampleCount: number;
}

export interface ConsentRecord {
  id: number;
  processingPreference: ProcessingPreference;
  grantedAt: string;
  version: number;
  syncStatus: string;
}

export interface TrustedContact {
  id: string;
  name: string;
  phone: string;
  relationship: string;
  notificationTier: 'crisis_only' | 'elevated_concern' | 'all_alerts';
}

export interface CrisisHotline {
  country: string;
  name: string;
  number: string;
  description: string;
  isTextLine: boolean;
  actionUri: string;
}

export interface PinVerifyResult {
  authenticated: boolean;
  remainingAttempts: number;
  lockedUntil: string | null;
}

export interface RecordingStatus {
  isRecording: boolean;
  durationMs: number;
  amplitude: number;
  silenceDetected: boolean;
  source: string;
}

export interface CheckInSubmissionResult {
  record: CheckInRecord;
  baseline: BaselineComparison;
  usedEdgeFallback: boolean;
}

export interface AppBootstrapState {
  hasProfile: boolean;
  authMethod: 'biometric' | 'pin' | null;
  isAuthenticated: boolean;
  hasCompletedOnboarding: boolean;
  hasBiometricConsent: boolean;
  processingPreference: ProcessingPreference | null;
  hasResearchConsentChoice: boolean;
  hasTrustedCircleSetup: boolean;
  hasAcknowledgedDisclaimers: boolean;
  hasCompletedFirstCheckIn: boolean;
  activeTone: ToneLevel;
  latestCheckIn: CheckInRecord | null;
  baseline: BaselineComparison | null;
}

export interface PocStatusReport {
  sqlcipherVerified: boolean;
  mfccFrames: number;
  mfccCoefficients: number;
  mlInferenceMs: number;
  mlEngine: string;
  detectedEmotion: Emotion;
  readinessScore: number;
  toneLevel: ToneLevel;
  coachResponse: string;
}

export function isTauriRuntime(): boolean {
  return typeof window !== 'undefined' && '__TAURI_INTERNALS__' in window;
}

// In-memory browser preview store so the full Epic 1-2 & Epic 7 flows can be tested in `pnpm dev:web`.
const previewStore = {
  pin: null as string | null,
  failedAttempts: 0,
  contacts: [] as TrustedContact[],
  checkIns: [] as CheckInRecord[],
  sync: {
    isOnline: typeof navigator !== 'undefined' ? navigator.onLine : true,
    isSignedIn: false,
    cloudEmail: null,
    cloudApiUrl: 'http://localhost:8085',
    pendingCount: 0,
    lastSyncedAt: null,
    lastError: null,
  } as SyncStatus,
  boot: {
    hasProfile: false,
    authMethod: null,
    isAuthenticated: false,
    hasCompletedOnboarding: false,
    hasBiometricConsent: false,
    processingPreference: null,
    hasResearchConsentChoice: false,
    hasTrustedCircleSetup: false,
    hasAcknowledgedDisclaimers: false,
    hasCompletedFirstCheckIn: false,
    activeTone: 'standard',
    latestCheckIn: null,
    baseline: null,
  } as AppBootstrapState,
};

const OFFLINE_HOTLINES: CrisisHotline[] = [
  {
    country: 'FR',
    name: 'Numéro national de prévention du suicide',
    number: '3114',
    description: 'Gratuit, confidentiel, accessible 24h/24 et 7j/7 en France.',
    isTextLine: false,
    actionUri: 'tel:3114',
  },
  {
    country: 'FR',
    name: 'Urgences européennes',
    number: '112',
    description: "Numéro d'urgence gratuit partout en Europe (24h/24).",
    isTextLine: false,
    actionUri: 'tel:112',
  },
  {
    country: 'US',
    name: '988 Suicide & Crisis Lifeline',
    number: '988',
    description: '24/7 free, confidential support for people in distress.',
    isTextLine: false,
    actionUri: 'tel:988',
  },
  {
    country: 'US',
    name: 'Crisis Text Line',
    number: '741741',
    description: 'Text HOME to connect with a trained crisis counselor.',
    isTextLine: true,
    actionUri: 'sms:741741?body=HOME',
  },
  {
    country: 'UK',
    name: 'Samaritans',
    number: '116 123',
    description: 'Free 24/7 confidential listening support across the UK & Ireland.',
    isTextLine: false,
    actionUri: 'tel:116123',
  },
  {
    country: 'INTL',
    name: 'Find A Helpline (International)',
    number: 'findahelpline.com',
    description: 'Free, confidential support in 130+ countries.',
    isTextLine: false,
    actionUri: 'https://findahelpline.com/',
  },
];

export async function bootstrapAppState(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) return structuredClone(previewStore.boot);
  return invoke<AppBootstrapState>('bootstrap_app_state');
}

export async function setupPinAuth(pin: string): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.pin = pin;
    previewStore.failedAttempts = 0;
    previewStore.boot.hasProfile = true;
    previewStore.boot.authMethod = 'pin';
    previewStore.boot.isAuthenticated = true;
    return structuredClone(previewStore.boot);
  }
  return invoke<AppBootstrapState>('setup_pin_auth', { pin });
}

export async function verifyPinAuth(pin: string): Promise<PinVerifyResult> {
  if (!isTauriRuntime()) {
    if (previewStore.pin === pin) {
      previewStore.failedAttempts = 0;
      previewStore.boot.isAuthenticated = true;
      return { authenticated: true, remainingAttempts: 5, lockedUntil: null };
    }
    previewStore.failedAttempts += 1;
    return {
      authenticated: false,
      remainingAttempts: Math.max(0, 5 - previewStore.failedAttempts),
      lockedUntil: null,
    };
  }
  return invoke<PinVerifyResult>('verify_pin_auth', { pin });
}

export async function lockSession(): Promise<void> {
  if (!isTauriRuntime()) {
    previewStore.boot.isAuthenticated = false;
    return;
  }
  await invoke('lock_session');
}

export async function completeOnboarding(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasCompletedOnboarding = true;
    return structuredClone(previewStore.boot);
  }
  return invoke<AppBootstrapState>('complete_onboarding');
}

export async function saveBiometricConsent(
  preference: ProcessingPreference,
): Promise<ConsentRecord> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasBiometricConsent = true;
    previewStore.boot.processingPreference = preference;
    return {
      id: 1,
      processingPreference: preference,
      grantedAt: new Date().toISOString(),
      version: 1,
      syncStatus: 'pending',
    };
  }
  return invoke<ConsentRecord>('save_biometric_consent', { preference });
}

export async function saveResearchConsent(optedIn: boolean): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasResearchConsentChoice = true;
    return structuredClone(previewStore.boot);
  }
  return invoke<AppBootstrapState>('save_research_consent', { optedIn });
}

export async function getTrustedContacts(): Promise<TrustedContact[]> {
  if (!isTauriRuntime()) return structuredClone(previewStore.contacts);
  return invoke<TrustedContact[]>('get_trusted_contacts');
}

export async function saveTrustedContacts(
  contacts: TrustedContact[],
): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.contacts = structuredClone(contacts);
    previewStore.boot.hasTrustedCircleSetup = true;
    return structuredClone(previewStore.boot);
  }
  return invoke<AppBootstrapState>('save_trusted_contacts', { contacts });
}

export async function skipTrustedCircle(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasTrustedCircleSetup = true;
    return structuredClone(previewStore.boot);
  }
  return invoke<AppBootstrapState>('skip_trusted_circle');
}

export async function acknowledgeDisclaimers(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasAcknowledgedDisclaimers = true;
    return structuredClone(previewStore.boot);
  }
  return invoke<AppBootstrapState>('acknowledge_disclaimers');
}

export async function getCrisisHotlines(countryCode?: string): Promise<CrisisHotline[]> {
  if (!isTauriRuntime()) {
    if (!countryCode || countryCode === 'ALL') return OFFLINE_HOTLINES;
    return OFFLINE_HOTLINES.filter(h => h.country === countryCode || h.country === 'INTL');
  }
  return invoke<CrisisHotline[]>('get_crisis_hotlines', { countryCode: countryCode ?? null });
}

export async function getLatestConsent(): Promise<ConsentRecord | null> {
  if (!isTauriRuntime()) {
    if (!previewStore.boot.hasBiometricConsent || !previewStore.boot.processingPreference) {
      return null;
    }
    return {
      id: 1,
      processingPreference: previewStore.boot.processingPreference,
      grantedAt: new Date().toISOString(),
      version: 1,
      syncStatus: 'pending',
    };
  }
  return invoke<ConsentRecord | null>('get_latest_consent');
}

export async function startNativeRecording(): Promise<RecordingStatus> {
  if (!isTauriRuntime()) {
    throw new Error('no_native_microphone: browser preview');
  }
  return invoke<RecordingStatus>('start_native_recording');
}

export async function pollRecordingStatus(): Promise<RecordingStatus> {
  if (!isTauriRuntime()) {
    return {
      isRecording: false,
      durationMs: 0,
      amplitude: 0,
      silenceDetected: false,
      source: 'preview',
    };
  }
  return invoke<RecordingStatus>('poll_recording_status');
}

export async function cancelNativeRecording(): Promise<void> {
  if (!isTauriRuntime()) return;
  await invoke('cancel_native_recording');
}

export async function discardPendingAudio(): Promise<void> {
  if (!isTauriRuntime()) return;
  await invoke('discard_pending_audio');
}

export async function stopAndAnalyzeNativeRecording(): Promise<CheckInSubmissionResult> {
  return invoke<CheckInSubmissionResult>('stop_and_analyze_native_recording');
}

export async function analyzePcmCheckIn(
  samples: number[],
  sampleRate: number,
  durationMs: number,
): Promise<CheckInSubmissionResult> {
  if (!isTauriRuntime()) {
    return performCheckIn(durationMs);
  }
  return invoke<CheckInSubmissionResult>('analyze_pcm_check_in', {
    samples,
    sampleRate,
    durationMs,
  });
}

export async function retryPendingCheckIn(
  useEdgeFallback: boolean,
): Promise<CheckInSubmissionResult> {
  if (!isTauriRuntime()) {
    const res = await performCheckIn(1200);
    return { ...res, usedEdgeFallback: useEdgeFallback };
  }
  return invoke<CheckInSubmissionResult>('retry_pending_check_in', { useEdgeFallback });
}

export async function performCheckIn(durationMs: number): Promise<CheckInSubmissionResult> {
  if (!isTauriRuntime()) {
    const id = previewStore.checkIns.length + 1;
    const record: CheckInRecord = {
      id,
      clientUuid: crypto.randomUUID(),
      readinessScore: 7,
      emotionDetected: 'calm',
      processingType: previewStore.boot.processingPreference ?? 'edge',
      durationMs,
      timestamp: new Date().toISOString(),
      coachResponse:
        "I'm hearing calm, steady energy today. That's a good foundation to build on.",
      secondaryEmotions: ['focused'],
      intensity: 'moderate',
      confidence: 0.78,
      confirmedEmotion: null,
      isConfirmed: false,
      wasCorrected: false,
      userNotes: null,
      toneLevel: 'standard',
    };
    previewStore.checkIns.unshift(record);
    previewStore.sync.pendingCount += 1;
    previewStore.boot.hasCompletedFirstCheckIn = true;
    previewStore.boot.latestCheckIn = record;
    const sampleCount = previewStore.checkIns.length;
    const avg =
      sampleCount >= 2
        ? previewStore.checkIns.slice(0, 7).reduce((a, b) => a + b.readinessScore, 0) /
          Math.min(7, sampleCount)
        : null;
    const baseline: BaselineComparison = {
      currentScore: record.readinessScore,
      baselineAverage: avg !== null ? Math.round(avg * 10) / 10 : null,
      delta: avg !== null ? Math.round((record.readinessScore - avg) * 10) / 10 : null,
      sampleCount,
    };
    previewStore.boot.baseline = baseline;
    return { record, baseline, usedEdgeFallback: false };
  }
  return invoke<CheckInSubmissionResult>('perform_check_in', { durationMs });
}

export async function confirmCheckIn(
  checkInId: number,
  confirmedEmotion: Emotion,
  notes: string | null,
): Promise<void> {
  if (!isTauriRuntime()) {
    const target = previewStore.checkIns.find(c => c.id === checkInId);
    if (target) {
      target.confirmedEmotion = confirmedEmotion;
      target.isConfirmed = true;
      target.wasCorrected = target.emotionDetected !== confirmedEmotion;
      target.userNotes = notes;
    }
    return;
  }
  await invoke('confirm_check_in', { checkInId, confirmedEmotion, notes });
}

export async function getRecentCheckIns(limit = 10): Promise<CheckInRecord[]> {
  if (!isTauriRuntime()) return structuredClone(previewStore.checkIns.slice(0, limit));
  return invoke<CheckInRecord[]>('get_recent_check_ins', { limit });
}

export async function getCheckInHistory(days = 7): Promise<CheckInRecord[]> {
  if (!isTauriRuntime()) {
    const cutoff = Date.now() - days * 24 * 3600 * 1000;
    return structuredClone(
      previewStore.checkIns.filter(c => new Date(c.timestamp).getTime() >= cutoff),
    );
  }
  return invoke<CheckInRecord[]>('get_check_in_history', { days });
}

export async function getCachedPatternSummary(
  days = 7,
  isOnline = true,
): Promise<CachedPatternSummary> {
  if (!isTauriRuntime()) {
    const list = await getCheckInHistory(days);
    if (list.length === 0) {
      return {
        periodDays: days,
        checkInCount: 0,
        averageReadiness: null,
        dominantEmotion: null,
        trendDirection: 'insufficient_data',
        note: isOnline
          ? 'Complete a few check-ins to unlock personalized pattern insights.'
          : 'Offline local cache has no check-ins in this period yet.',
        generatedAt: new Date().toISOString(),
      };
    }
    const avg = list.reduce((a, b) => a + b.readinessScore, 0) / list.length;
    return {
      periodDays: days,
      checkInCount: list.length,
      averageReadiness: Math.round(avg * 10) / 10,
      dominantEmotion: list[0].confirmedEmotion ?? list[0].emotionDetected,
      trendDirection: 'steady',
      note: isOnline
        ? `Computed from ${list.length} local check-in(s) over the last ${days} days.`
        : `Showing offline cached insights from ${list.length} local check-in(s). Cloud insights resume when online.`,
      generatedAt: new Date().toISOString(),
    };
  }
  return invoke<CachedPatternSummary>('get_cached_pattern_summary', { days, isOnline });
}

export async function getSyncStatus(): Promise<SyncStatus> {
  if (!isTauriRuntime()) {
    previewStore.sync.isOnline = typeof navigator !== 'undefined' ? navigator.onLine : true;
    return structuredClone(previewStore.sync);
  }
  return invoke<SyncStatus>('get_sync_status');
}

export async function cloudRegister(
  email: string,
  password: string,
  deviceName: string,
  apiUrl?: string,
): Promise<SyncStatus> {
  if (!isTauriRuntime()) {
    previewStore.sync = {
      isOnline: true,
      isSignedIn: true,
      cloudEmail: email.trim().toLowerCase(),
      cloudApiUrl: apiUrl?.trim() || previewStore.sync.cloudApiUrl,
      pendingCount: 0,
      lastSyncedAt: new Date().toISOString(),
      lastError: null,
    };
    return structuredClone(previewStore.sync);
  }
  return invoke<SyncStatus>('cloud_register', {
    email,
    password,
    deviceName,
    apiUrl: apiUrl?.trim() || null,
  });
}

export async function cloudLogin(
  email: string,
  password: string,
  deviceName: string,
  apiUrl?: string,
): Promise<SyncStatus> {
  if (!isTauriRuntime()) {
    previewStore.sync = {
      isOnline: true,
      isSignedIn: true,
      cloudEmail: email.trim().toLowerCase(),
      cloudApiUrl: apiUrl?.trim() || previewStore.sync.cloudApiUrl,
      pendingCount: 0,
      lastSyncedAt: new Date().toISOString(),
      lastError: null,
    };
    return structuredClone(previewStore.sync);
  }
  return invoke<SyncStatus>('cloud_login', {
    email,
    password,
    deviceName,
    apiUrl: apiUrl?.trim() || null,
  });
}

export async function cloudLogout(): Promise<SyncStatus> {
  if (!isTauriRuntime()) {
    previewStore.sync.isSignedIn = false;
    previewStore.sync.cloudEmail = null;
    previewStore.sync.lastError = null;
    return structuredClone(previewStore.sync);
  }
  return invoke<SyncStatus>('cloud_logout');
}

export async function triggerSyncNow(): Promise<SyncStatus> {
  if (!isTauriRuntime()) {
    const online = typeof navigator !== 'undefined' ? navigator.onLine : true;
    previewStore.sync.isOnline = online;
    if (online && previewStore.sync.isSignedIn) {
      previewStore.sync.pendingCount = 0;
      previewStore.sync.lastSyncedAt = new Date().toISOString();
      previewStore.sync.lastError = null;
    }
    return structuredClone(previewStore.sync);
  }
  return invoke<SyncStatus>('trigger_sync_now');
}

export async function runPocPipeline(): Promise<PocStatusReport> {
  if (!isTauriRuntime()) {
    return {
      sqlcipherVerified: false,
      mfccFrames: 118,
      mfccCoefficients: 13,
      mlInferenceMs: 4,
      mlEngine: 'browser preview mock (run inside Tauri 2 for Rust SQLCipher + tract)',
      detectedEmotion: 'calm',
      readinessScore: 7,
      toneLevel: 'standard',
      coachResponse:
        "I'm hearing calm, steady energy today. That's a good foundation to build on.",
    };
  }
  return invoke<PocStatusReport>('run_poc_pipeline');
}

export async function openExternalUri(uri: string): Promise<void> {
  if (isTauriRuntime()) {
    await openUrl(uri);
    return;
  }
  window.open(uri, '_blank', 'noopener,noreferrer');
}
