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

export type TonePreference = 'auto' | 'standard' | 'neutral' | 'clinical';
export type CrisisSeverity = 'none' | 'elevated' | 'high' | 'critical';

export interface PatternInsight {
  kind: string;
  title: string;
  narrative: string;
  confidence: number;
  timeframeDays: number;
}

export interface TriggerCorrelation {
  triggerLabel: string;
  occurrences: number;
  avgReadiness: number;
  impactDelta: number;
  description: string;
}

export interface RecoveryPrediction {
  isDipping: boolean;
  expectedRecoveryDays: number | null;
  confidence: number;
  guidance: string;
}

export interface GuidanceRecommendation {
  id: string;
  category: string;
  title: string;
  description: string;
  actionLabel: string;
  actionRoute: string | null;
  externalUri: string | null;
}

export interface MusicPlaylist {
  id: string;
  title: string;
  moodTarget: string;
  provider: string;
  description: string;
  uri: string;
}

export interface PatternIntelligenceReport {
  periodDays: number;
  checkInCount: number;
  averageReadiness: number | null;
  dominantEmotion: Emotion | null;
  trendDirection: string;
  patterns: PatternInsight[];
  triggers: TriggerCorrelation[];
  recovery: RecoveryPrediction;
  monthlyNarrative: string;
  recommendations: GuidanceRecommendation[];
  playlists: MusicPlaylist[];
  generatedAt: string;
}

export interface CrisisAssessment {
  severity: CrisisSeverity;
  recommendedTone: ToneLevel;
  triggersImOkayPrompt: boolean;
  reasons: string[];
  notifyEligibleContacts: number;
  postCrisisFollowUpDue: boolean;
}

export interface CrisisAuditEntry {
  id: number;
  eventType: string;
  severity: CrisisSeverity;
  details: string;
  timestamp: string;
}

export interface TrustedCircleAlertResult {
  sentCount: number;
  deliveredChannels: string[];
  fallbackManualSms: boolean;
  auditEntry: CrisisAuditEntry;
}

export interface ProfessionalResource {
  name: string;
  category: string;
  description: string;
  region: string;
  uri: string;
}

export interface DataOwnershipSummary {
  totalCheckIns: number;
  totalConsents: number;
  trustedContactsCount: number;
  crisisAuditCount: number;
  processingPreference: ProcessingPreference | null;
  researchOptedIn: boolean;
  tonePreference: TonePreference;
  sqlcipherEncrypted: boolean;
  trustedCircleSeparateKey: boolean;
  cloudSyncedEmail: string | null;
  oldestCheckIn: string | null;
  newestCheckIn: string | null;
}

export interface DataExportBundle {
  format: string;
  filename: string;
  content: string;
  exportedAt: string;
}

export interface DeleteAccountResult {
  localWiped: boolean;
  cloudDeleted: boolean;
  message: string;
}

export type NotificationCategory =
  | 'morning_reminder'
  | 'pattern_insight'
  | 'weekly_summary'
  | 'crisis_check_in';

export interface NotificationSettings {
  morningReminderEnabled: boolean;
  morningReminderTime: string;
  patternInsightsEnabled: boolean;
  weeklySummaryEnabled: boolean;
  weeklySummaryDay: string;
  crisisCheckInsEnabled: boolean;
  quietHoursEnabled: boolean;
  quietHoursStart: string;
  quietHoursEnd: string;
  respectSystemDnd: boolean;
  crisisDndOverride: boolean;
  updatedAt: string;
}

export interface NotificationEvaluation {
  category: NotificationCategory;
  allowed: boolean;
  bypassesDnd: boolean;
  title: string;
  body: string;
  deepLink: string;
  reason: string;
}

export interface WidgetSnapshot {
  hasCheckInToday: boolean;
  readinessScore: number | null;
  baselineStatus: 'above' | 'at' | 'below' | 'building' | string;
  baselineAverage: number | null;
  lastCheckInIso: string | null;
  deepLinkDashboard: string;
  deepLinkCheckIn: string;
  updatedAt: string;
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

/** Plain JSON clone safe for Svelte 5 `$state` reactive proxies (unlike `structuredClone`). */
function clonePlain<T>(value: T): T {
  return JSON.parse(JSON.stringify(value)) as T;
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
  if (!isTauriRuntime()) return clonePlain(previewStore.boot);
  return invoke<AppBootstrapState>('bootstrap_app_state');
}

export async function setupPinAuth(pin: string): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.pin = pin;
    previewStore.failedAttempts = 0;
    previewStore.boot.hasProfile = true;
    previewStore.boot.authMethod = 'pin';
    previewStore.boot.isAuthenticated = true;
    return clonePlain(previewStore.boot);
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
    return clonePlain(previewStore.boot);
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
    return clonePlain(previewStore.boot);
  }
  return invoke<AppBootstrapState>('save_research_consent', { optedIn });
}

export async function getTrustedContacts(): Promise<TrustedContact[]> {
  if (!isTauriRuntime()) return clonePlain(previewStore.contacts);
  return invoke<TrustedContact[]>('get_trusted_contacts');
}

export async function saveTrustedContacts(
  contacts: TrustedContact[],
): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.contacts = clonePlain(contacts);
    previewStore.boot.hasTrustedCircleSetup = true;
    return clonePlain(previewStore.boot);
  }
  return invoke<AppBootstrapState>('save_trusted_contacts', { contacts });
}

export async function skipTrustedCircle(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasTrustedCircleSetup = true;
    return clonePlain(previewStore.boot);
  }
  return invoke<AppBootstrapState>('skip_trusted_circle');
}

export async function acknowledgeDisclaimers(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.hasAcknowledgedDisclaimers = true;
    return clonePlain(previewStore.boot);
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

export async function stopAndAnalyzeNativeRecording(
  locale: 'en' | 'fr' = 'en',
): Promise<CheckInSubmissionResult> {
  return invoke<CheckInSubmissionResult>('stop_and_analyze_native_recording', { locale });
}

export async function analyzePcmCheckIn(
  samples: number[],
  sampleRate: number,
  durationMs: number,
  locale: 'en' | 'fr' = 'en',
): Promise<CheckInSubmissionResult> {
  if (!isTauriRuntime()) {
    return performCheckIn(durationMs, locale);
  }
  return invoke<CheckInSubmissionResult>('analyze_pcm_check_in', {
    samples,
    sampleRate,
    durationMs,
    locale,
  });
}

export async function retryPendingCheckIn(
  useEdgeFallback: boolean,
  locale: 'en' | 'fr' = 'en',
): Promise<CheckInSubmissionResult> {
  if (!isTauriRuntime()) {
    const res = await performCheckIn(1200, locale);
    return { ...res, usedEdgeFallback: useEdgeFallback };
  }
  return invoke<CheckInSubmissionResult>('retry_pending_check_in', {
    useEdgeFallback,
    locale,
  });
}

export async function performCheckIn(
  durationMs: number,
  locale: 'en' | 'fr' = 'en',
): Promise<CheckInSubmissionResult> {
  if (!isTauriRuntime()) {
    const id = previewStore.checkIns.length + 1;
    const isFr = locale === 'fr';
    const record: CheckInRecord = {
      id,
      clientUuid: crypto.randomUUID(),
      readinessScore: 7,
      emotionDetected: 'calm',
      processingType: previewStore.boot.processingPreference ?? 'edge',
      durationMs,
      timestamp: new Date().toISOString(),
      coachResponse: isFr
        ? "J'entends une énergie calme et posée aujourd'hui. C'est une belle base sur laquelle vous appuyer. Je perçois aussi une touche d'énergie concentrée."
        : "I'm hearing calm, steady energy today. That's a good foundation to build on.",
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
  return invoke<CheckInSubmissionResult>('perform_check_in', { durationMs, locale });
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
  if (!isTauriRuntime()) return clonePlain(previewStore.checkIns.slice(0, limit));
  return invoke<CheckInRecord[]>('get_recent_check_ins', { limit });
}

export async function getCheckInHistory(days = 7): Promise<CheckInRecord[]> {
  if (!isTauriRuntime()) {
    const cutoff = Date.now() - days * 24 * 3600 * 1000;
    return clonePlain(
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
    return clonePlain(previewStore.sync);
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
    return clonePlain(previewStore.sync);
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
    return clonePlain(previewStore.sync);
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
    return clonePlain(previewStore.sync);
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
    return clonePlain(previewStore.sync);
  }
  return invoke<SyncStatus>('trigger_sync_now');
}

// --- Phase 4 IPC Wrappers (Epics 3, 4 & 5) ---

let previewTonePref: TonePreference = 'auto';
let previewResearchOptIn = false;
const previewAudits: CrisisAuditEntry[] = [];

const PREVIEW_PRO_RESOURCES_EN: ProfessionalResource[] = [
  {
    name: 'Mon Soutien Psy (Assurance Maladie)',
    category: 'Reimbursed Therapy',
    description: 'Up to 12 reimbursed psychologist sessions per year across France.',
    region: 'FR',
    uri: 'https://monsoutienpsy.ameli.fr/',
  },
  {
    name: 'Psychology Today Therapist Directory',
    category: 'Licensed Therapists',
    description: 'Filter licensed therapists by insurance, specialty, and tele-health.',
    region: 'US',
    uri: 'https://www.psychologytoday.com/us/therapists',
  },
  {
    name: 'NHS Talking Therapies',
    category: 'Public Therapy',
    description: 'Free, confidential evidence-based talking therapies in England.',
    region: 'UK',
    uri: 'https://www.nhs.uk/mental-health/talking-therapies-medicine-treatments/',
  },
  {
    name: 'Find A Helpline — Global Directory',
    category: 'International Care',
    description: 'Verified mental health professionals and free support in 130+ countries.',
    region: 'INTL',
    uri: 'https://findahelpline.com/',
  },
];

const PREVIEW_PRO_RESOURCES_FR: ProfessionalResource[] = [
  {
    name: 'Mon Soutien Psy (Assurance Maladie)',
    category: 'Psychologues remboursés',
    description: "Jusqu'à 12 séances de psychologue remboursées par an partout en France.",
    region: 'FR',
    uri: 'https://monsoutienpsy.ameli.fr/',
  },
  {
    name: 'Psychology Today — Annuaire Thérapeutes',
    category: 'Thérapeutes agréés',
    description: 'Recherche de psychothérapeutes agréés par spécialité et téléconsultation.',
    region: 'US',
    uri: 'https://www.psychologytoday.com/us/therapists',
  },
  {
    name: 'NHS Talking Therapies',
    category: 'Thérapie publique',
    description: 'Accompagnement psychologique gratuit et confidentiel en Angleterre.',
    region: 'UK',
    uri: 'https://www.nhs.uk/mental-health/talking-therapies-medicine-treatments/',
  },
  {
    name: 'Find A Helpline — Annuaire mondial',
    category: 'Soutien international',
    description: "Lignes d'écoute vérifiées et soutien gratuit dans plus de 130 pays.",
    region: 'INTL',
    uri: 'https://findahelpline.com/',
  },
];

export async function getPatternIntelligence(
  days = 30,
  locale: 'en' | 'fr' = 'en',
): Promise<PatternIntelligenceReport> {
  if (!isTauriRuntime()) {
    const isFr = locale === 'fr';
    const list = await getCheckInHistory(days);
    const avg =
      list.length > 0
        ? Math.round((list.reduce((a, b) => a + b.readinessScore, 0) / list.length) * 10) / 10
        : null;
    const latest = list[0];
    const dipping = latest ? latest.readinessScore <= 4 : false;
    return {
      periodDays: days,
      checkInCount: list.length,
      averageReadiness: avg,
      dominantEmotion: latest ? (latest.confirmedEmotion ?? latest.emotionDetected) : null,
      trendDirection: dipping ? 'dipping' : 'steady',
      patterns:
        list.length >= 2
          ? [
              {
                kind: 'consistent_baseline',
                title: isFr ? 'Rythme émotionnel régulier' : 'Consistent emotional rhythm',
                narrative: isFr
                  ? `Votre disponibilité moyenne est de ${avg ?? 7}/10 sur ${list.length} check-in(s) récent(s).`
                  : `Your readiness averaged ${avg ?? 7}/10 across ${list.length} recent check-in(s).`,
                confidence: 0.82,
                timeframeDays: days,
              },
            ]
          : [],
      triggers: [],
      recovery: {
        isDipping: dipping,
        expectedRecoveryDays: dipping ? 2 : null,
        confidence: 0.72,
        guidance: dipping
          ? isFr
            ? 'Les baisses comme celle-ci remontent généralement en ~2 jours avec du repos léger et moins de pression.'
            : 'Dips like this typically rebound within ~2 days with light rest and reduced pressure.'
          : isFr
            ? "Vous êtes proche de votre référence personnelle aujourd'hui — continuez à avancer en douceur."
            : 'You are near your personal baseline today — keep pacing gently.',
      },
      monthlyNarrative: isFr
        ? `Sur ${list.length} check-in(s) au cours des ${days} derniers jours, votre disponibilité moyenne est de ${avg ?? '—'}/10.`
        : `Across ${list.length} check-in(s) in the last ${days} days, your average readiness is ${avg ?? '—'}/10.`,
      recommendations: [
        {
          id: 'breathing-coherent',
          category: 'grounding',
          title: isFr ? 'Respiration cohérente de 2 minutes' : '2-Minute Coherent Breathing',
          description: isFr
            ? 'Quatre cycles doux inspiration 4 s / expiration 6 s apaisent le système nerveux.'
            : 'Four cycles of 4s inhale / 6s exhale calm your nervous system.',
          actionLabel: isFr ? 'Démarrer la respiration' : 'Start Breathing',
          actionRoute: '/history#breathing',
          externalUri: null,
        },
        {
          id: 'deep-focus',
          category: 'momentum',
          title: isFr ? 'Protéger un créneau prioritaire' : 'Protect One Meaningful Block',
          description: isFr
            ? 'Orientez votre énergie vers une priorité calme avant de consulter vos messages.'
            : 'Channel your energy into one calm priority before checking messages.',
          actionLabel: isFr ? 'Nouveau check-in' : 'New Check-In',
          actionRoute: '/check-in',
          externalUri: null,
        },
      ],
      playlists: [
        {
          id: 'spotify-calm',
          title: isFr ? 'Calme ambiant profond' : 'Deep Ambient Calm',
          moodTarget: isFr ? 'Ancrage & concentration' : 'Grounding & Focus',
          provider: 'Spotify',
          description: isFr
            ? 'Piano ambiant lent et paysages sonores acoustiques.'
            : 'Slow ambient piano & acoustic soundscapes.',
          uri: 'https://open.spotify.com/search/ambient%20calm%20piano',
        },
        {
          id: 'apple-calm',
          title: isFr ? 'Clarté acoustique' : 'Acoustic Clarity',
          moodTarget: isFr ? 'Énergie régulière' : 'Steady Energy',
          provider: 'Apple Music',
          description: isFr
            ? 'Instrumentaux minimalistes chaleureux pour un élan tranquille.'
            : 'Warm minimal instrumentals for quiet momentum.',
          uri: 'https://music.apple.com/search?term=acoustic%20calm',
        },
      ],
      generatedAt: new Date().toISOString(),
    };
  }
  return invoke<PatternIntelligenceReport>('get_pattern_intelligence', { days, locale });
}

export async function setTonePreference(preference: TonePreference): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewTonePref = preference;
    if (preference !== 'auto') {
      previewStore.boot.activeTone = preference;
    }
    return clonePlain(previewStore.boot);
  }
  return invoke<AppBootstrapState>('set_tone_preference', { preference });
}

export async function getCrisisAssessment(
  locale: 'en' | 'fr' = 'en',
): Promise<CrisisAssessment> {
  if (!isTauriRuntime()) {
    const isFr = locale === 'fr';
    const latest = previewStore.checkIns[0];
    const score = latest?.readinessScore ?? 7;
    const high = score <= 2;
    const elevated = score <= 3 && !high;
    return {
      severity: high ? 'high' : elevated ? 'elevated' : 'none',
      recommendedTone: high ? 'clinical' : elevated ? 'neutral' : previewStore.boot.activeTone,
      triggersImOkayPrompt: high,
      reasons: high
        ? [
            isFr
              ? 'Le dernier score de disponibilité indique une tension élevée.'
              : 'Latest readiness score indicates high strain.',
          ]
        : [],
      notifyEligibleContacts: previewStore.contacts.length,
      postCrisisFollowUpDue: previewAudits.some(
        a => a.severity === 'high' || a.severity === 'critical',
      ),
    };
  }
  return invoke<CrisisAssessment>('get_crisis_assessment', { locale });
}

export async function respondImOkay(isOkay: boolean, note?: string): Promise<CrisisAuditEntry> {
  if (!isTauriRuntime()) {
    const entry: CrisisAuditEntry = {
      id: previewAudits.length + 1,
      eventType: isOkay ? 'im_okay_confirmed' : 'im_okay_needs_support',
      severity: isOkay ? 'elevated' : 'high',
      details: note || (isOkay ? 'User confirmed they are safe.' : 'User requested support.'),
      timestamp: new Date().toISOString(),
    };
    previewAudits.unshift(entry);
    return entry;
  }
  return invoke<CrisisAuditEntry>('respond_im_okay', { isOkay, note: note ?? null });
}

export async function completePostCrisisFollowup(note?: string): Promise<CrisisAuditEntry> {
  if (!isTauriRuntime()) {
    const entry: CrisisAuditEntry = {
      id: previewAudits.length + 1,
      eventType: 'post_crisis_followup_completed',
      severity: 'none',
      details: note || 'Completed gentle follow-up check.',
      timestamp: new Date().toISOString(),
    };
    previewAudits.unshift(entry);
    return entry;
  }
  return invoke<CrisisAuditEntry>('complete_post_crisis_followup', { note: note ?? null });
}

export async function notifyTrustedCircle(
  message: string,
  severity: CrisisSeverity,
  userConfirmed: boolean,
): Promise<TrustedCircleAlertResult> {
  if (!isTauriRuntime()) {
    const entry: CrisisAuditEntry = {
      id: previewAudits.length + 1,
      eventType: 'trusted_circle_notified',
      severity,
      details: `Preview alert for ${previewStore.contacts.length} contact(s): ${message}`,
      timestamp: new Date().toISOString(),
    };
    previewAudits.unshift(entry);
    return {
      sentCount: previewStore.contacts.length,
      deliveredChannels: ['preview_sms'],
      fallbackManualSms: previewStore.contacts.length === 0,
      auditEntry: entry,
    };
  }
  return invoke<TrustedCircleAlertResult>('notify_trusted_circle', {
    message,
    severity,
    userConfirmed,
  });
}

export async function getProfessionalResources(
  region?: string,
  locale: 'en' | 'fr' = 'en',
): Promise<ProfessionalResource[]> {
  if (!isTauriRuntime()) {
    const list = locale === 'fr' ? PREVIEW_PRO_RESOURCES_FR : PREVIEW_PRO_RESOURCES_EN;
    if (!region || region === 'ALL') return list;
    return list.filter(r => r.region === region || r.region === 'INTL');
  }
  return invoke<ProfessionalResource[]>('get_professional_resources', {
    region: region ?? null,
    locale,
  });
}

export async function getCrisisAuditLogs(days = 90): Promise<CrisisAuditEntry[]> {
  if (!isTauriRuntime()) return clonePlain(previewAudits);
  return invoke<CrisisAuditEntry[]>('get_crisis_audit_logs', { days });
}

export async function getDataOwnershipSummary(): Promise<DataOwnershipSummary> {
  if (!isTauriRuntime()) {
    return {
      totalCheckIns: previewStore.checkIns.length,
      totalConsents: previewStore.boot.hasBiometricConsent ? 1 : 0,
      trustedContactsCount: previewStore.contacts.length,
      crisisAuditCount: previewAudits.length,
      processingPreference: previewStore.boot.processingPreference,
      researchOptedIn: previewResearchOptIn,
      tonePreference: previewTonePref,
      sqlcipherEncrypted: false,
      trustedCircleSeparateKey: true,
      cloudSyncedEmail: previewStore.sync.cloudEmail,
      oldestCheckIn: previewStore.checkIns.at(-1)?.timestamp ?? null,
      newestCheckIn: previewStore.checkIns[0]?.timestamp ?? null,
    };
  }
  return invoke<DataOwnershipSummary>('get_data_ownership_summary');
}

export async function exportUserData(format: 'csv' | 'json' | 'report'): Promise<DataExportBundle> {
  if (!isTauriRuntime()) {
    const date = new Date().toISOString().slice(0, 10);
    const content =
      format === 'csv'
        ? 'timestamp,readiness_score,emotion\n' +
          previewStore.checkIns
            .map(c => `${c.timestamp},${c.readinessScore},${c.emotionDetected}`)
            .join('\n')
        : format === 'report'
          ? `# MoodVoice Wellness Summary (${date})\n\nCheck-ins: ${previewStore.checkIns.length}\n`
          : JSON.stringify({ checkIns: previewStore.checkIns, audits: previewAudits }, null, 2);
    return {
      format,
      filename: `moodvoice-export-${date}.${format === 'report' ? 'md' : format}`,
      content,
      exportedAt: new Date().toISOString(),
    };
  }
  return invoke<DataExportBundle>('export_user_data', { format });
}

export async function updateProcessingPreference(
  preference: ProcessingPreference,
): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    previewStore.boot.processingPreference = preference;
    previewStore.boot.hasBiometricConsent = true;
    return clonePlain(previewStore.boot);
  }
  return invoke<AppBootstrapState>('update_processing_preference', { preference });
}

export async function deleteAllData(): Promise<DeleteAccountResult> {
  if (!isTauriRuntime()) {
    previewStore.pin = null;
    previewStore.contacts = [];
    previewStore.checkIns = [];
    previewAudits.length = 0;
    previewResearchOptIn = false;
    previewStore.sync.isSignedIn = false;
    previewStore.sync.cloudEmail = null;
    previewStore.boot = {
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
    };
    return {
      localWiped: true,
      cloudDeleted: false,
      message: 'All preview vault records have been permanently wiped.',
    };
  }
  return invoke<DeleteAccountResult>('delete_all_data');
}

// --- Phase 5 IPC Wrappers (Epic 6: Notifications, Quiet Hours & Widgets) ---

let previewNotifSettings: NotificationSettings = {
  morningReminderEnabled: false,
  morningReminderTime: '07:00',
  patternInsightsEnabled: false,
  weeklySummaryEnabled: false,
  weeklySummaryDay: 'sunday',
  crisisCheckInsEnabled: true,
  quietHoursEnabled: true,
  quietHoursStart: '22:00',
  quietHoursEnd: '07:00',
  respectSystemDnd: true,
  crisisDndOverride: true,
  updatedAt: new Date().toISOString(),
};

export async function getNotificationSettings(): Promise<NotificationSettings> {
  if (!isTauriRuntime()) return clonePlain(previewNotifSettings);
  return invoke<NotificationSettings>('get_notification_settings');
}

export async function saveNotificationSettings(
  settings: NotificationSettings,
): Promise<NotificationSettings> {
  if (!isTauriRuntime()) {
    previewNotifSettings = { ...clonePlain(settings), updatedAt: new Date().toISOString() };
    return clonePlain(previewNotifSettings);
  }
  return invoke<NotificationSettings>('save_notification_settings', { settings });
}

export async function evaluateNotificationPolicy(
  category: NotificationCategory,
  localHour: number,
  localMinute: number,
  systemDndActive: boolean,
  locale: 'en' | 'fr' = 'en',
): Promise<NotificationEvaluation> {
  if (!isTauriRuntime()) {
    const isFr = locale === 'fr';
    const s = previewNotifSettings;
    const isCrisis = category === 'crisis_check_in';
    const enabled =
      category === 'morning_reminder'
        ? s.morningReminderEnabled
        : category === 'pattern_insight'
          ? s.patternInsightsEnabled
          : category === 'weekly_summary'
            ? s.weeklySummaryEnabled
            : s.crisisCheckInsEnabled;
    const parse = (hhmm: string) => {
      const [h, m] = hhmm.split(':').map(Number);
      return (h || 0) * 60 + (m || 0);
    };
    const now = localHour * 60 + localMinute;
    const start = parse(s.quietHoursStart);
    const end = parse(s.quietHoursEnd);
    const inQuiet =
      s.quietHoursEnabled &&
      (start < end ? now >= start && now < end : now >= start || now < end);
    const dnd = s.respectSystemDnd && systemDndActive;

    const title = isFr
      ? isCrisis
        ? 'Contrôle bienveillant'
        : category === 'morning_reminder'
          ? 'Disponibilité matinale'
          : category === 'pattern_insight'
            ? 'Tendance émotionnelle'
            : 'Résumé hebdomadaire'
      : isCrisis
        ? 'Gentle Check-In'
        : category === 'morning_reminder'
          ? 'Morning Readiness'
          : category === 'pattern_insight'
            ? 'Emotional Pattern Insight'
            : 'Weekly Reflection';
    const body = isFr
      ? isCrisis
        ? 'Petit contrôle en douceur — allez-vous bien en ce moment ? Un soutien reste à un tap.'
        : category === 'morning_reminder'
          ? 'Bonjour. Prêt(e) pour votre check-in vocal ?'
          : category === 'pattern_insight'
            ? 'Votre rythme émotionnel récent présente une tendance utile à consulter.'
            : 'Votre résumé émotionnel de la semaine est prêt.'
      : isCrisis
        ? 'Checking in gently — are you okay right now? Support is one tap away.'
        : category === 'morning_reminder'
          ? 'Good morning. Ready for your check-in?'
          : category === 'pattern_insight'
            ? 'Your recent emotional rhythm has a helpful update to review.'
            : 'Your weekly emotional summary is ready.';
    const deepLink = isCrisis
      ? 'moodvoice://crisis'
      : category === 'morning_reminder'
        ? 'moodvoice://check-in'
        : 'moodvoice://history';

    if (!enabled) {
      return {
        category,
        allowed: false,
        bypassesDnd: false,
        title,
        body,
        deepLink,
        reason: isFr
          ? 'Cette catégorie de notification est actuellement désactivée.'
          : 'This notification category is currently turned off.',
      };
    }
    if (isCrisis && s.crisisDndOverride) {
      return {
        category,
        allowed: true,
        bypassesDnd: inQuiet || dnd,
        title,
        body,
        deepLink,
        reason:
          inQuiet || dnd
            ? isFr
              ? 'Envoyée immédiatement via la priorité alerte de crise (contourne Heures calmes / NPD).'
              : 'Delivered immediately via Crisis Notification Override (bypasses Quiet Hours / DND).'
            : isFr
              ? 'Contrôle de sécurité envoyé immédiatement.'
              : 'Crisis safety check delivered immediately.',
      };
    }
    if (dnd || inQuiet) {
      return {
        category,
        allowed: false,
        bypassesDnd: false,
        title,
        body,
        deepLink,
        reason: dnd
          ? isFr
            ? 'Retenue pendant le mode Ne pas déranger du système.'
            : 'Held while system Do Not Disturb is active.'
          : isFr
            ? `Retenue pendant les Heures calmes (${s.quietHoursStart}–${s.quietHoursEnd}).`
            : `Held during Quiet Hours (${s.quietHoursStart}–${s.quietHoursEnd}).`,
      };
    }
    return {
      category,
      allowed: true,
      bypassesDnd: false,
      title,
      body,
      deepLink,
      reason: isFr
        ? 'Éligible pour un envoi calme immédiat.'
        : 'Eligible for immediate quiet delivery.',
    };
  }
  return invoke<NotificationEvaluation>('evaluate_notification_policy', {
    category,
    localHour,
    localMinute,
    systemDndActive,
    locale,
  });
}

export async function getWidgetSnapshot(): Promise<WidgetSnapshot> {
  if (!isTauriRuntime()) {
    const latest = previewStore.checkIns[0] ?? null;
    const today = new Date().toISOString().slice(0, 10);
    const hasToday = latest ? latest.timestamp.slice(0, 10) === today : false;
    const avg = previewStore.boot.baseline?.baselineAverage ?? null;
    const delta = previewStore.boot.baseline?.delta ?? null;
    const baselineStatus =
      delta === null ? 'building' : delta >= 0.5 ? 'above' : delta <= -0.5 ? 'below' : 'at';
    return {
      hasCheckInToday: hasToday,
      readinessScore: latest?.readinessScore ?? null,
      baselineStatus,
      baselineAverage: avg,
      lastCheckInIso: latest?.timestamp ?? null,
      deepLinkDashboard: 'moodvoice://dashboard',
      deepLinkCheckIn: 'moodvoice://check-in',
      updatedAt: new Date().toISOString(),
    };
  }
  return invoke<WidgetSnapshot>('get_widget_snapshot');
}

export async function registerPushToken(
  platform: 'ios' | 'android' | 'desktop',
  token: string,
  criticalAlertsGranted: boolean,
): Promise<boolean> {
  if (!isTauriRuntime()) return true;
  return invoke<boolean>('register_push_token', {
    platform,
    token,
    criticalAlertsGranted,
  });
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
