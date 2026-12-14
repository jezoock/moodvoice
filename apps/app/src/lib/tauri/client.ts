import { invoke } from '@tauri-apps/api/core';

export type ToneLevel = 'standard' | 'neutral' | 'clinical';
export type ProcessingPreference = 'edge' | 'cloud';

export interface CheckInRecord {
  id: number;
  readinessScore: number;
  emotionDetected: string;
  processingType: ProcessingPreference;
  durationMs: number;
  timestamp: string;
  coachResponse: string;
  secondaryEmotions: string[];
  intensity: 'mild' | 'moderate' | 'strong';
  confidence: number;
  toneLevel: ToneLevel;
}

export interface BaselineComparison {
  currentScore: number;
  baselineAverage: number | null;
  delta: number | null;
  sampleCount: number;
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
  detectedEmotion: string;
  readinessScore: number;
  toneLevel: ToneLevel;
  coachResponse: string;
}

export function isTauriRuntime(): boolean {
  return typeof window !== 'undefined' && '__TAURI_INTERNALS__' in window;
}

export async function bootstrapAppState(): Promise<AppBootstrapState> {
  if (!isTauriRuntime()) {
    return {
      hasProfile: true,
      authMethod: 'pin',
      isAuthenticated: true,
      hasCompletedOnboarding: true,
      hasBiometricConsent: true,
      processingPreference: 'edge',
      hasResearchConsentChoice: true,
      hasTrustedCircleSetup: true,
      hasAcknowledgedDisclaimers: true,
      hasCompletedFirstCheckIn: false,
      activeTone: 'standard',
      latestCheckIn: null,
      baseline: null,
    };
  }
  return invoke<AppBootstrapState>('bootstrap_app_state');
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
