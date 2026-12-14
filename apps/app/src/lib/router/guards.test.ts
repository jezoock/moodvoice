import { describe, expect, it } from 'vitest';
import type { AppBootstrapState } from '../tauri/client';
import { resolveGuardRedirect } from './guards';

const baseState = (overrides: Partial<AppBootstrapState> = {}): AppBootstrapState => ({
  hasProfile: true,
  authMethod: 'pin',
  isAuthenticated: true,
  hasCompletedOnboarding: true,
  hasBiometricConsent: true,
  processingPreference: 'edge',
  hasResearchConsentChoice: true,
  hasTrustedCircleSetup: true,
  hasAcknowledgedDisclaimers: true,
  hasCompletedFirstCheckIn: true,
  activeTone: 'standard',
  latestCheckIn: null,
  baseline: null,
  ...overrides,
});

describe('MoodVoice compliance route guards', () => {
  it('always allows /crisis even without profile or authentication (FR22)', () => {
    const state = baseState({ hasProfile: false, isAuthenticated: false });
    expect(resolveGuardRedirect('/crisis', state)).toBeNull();
  });

  it('redirects to /auth/setup when no profile exists', () => {
    const state = baseState({ hasProfile: false, isAuthenticated: false });
    expect(resolveGuardRedirect('/', state)).toBe('/auth/setup');
  });

  it('enforces BIPA consent before allowing voice check-in', () => {
    const state = baseState({ hasBiometricConsent: false });
    expect(resolveGuardRedirect('/check-in', state)).toBe('/consent');
  });

  it('allows home, history, notifications, and settings once full onboarding & consent funnel is complete', () => {
    expect(resolveGuardRedirect('/', baseState())).toBeNull();
    expect(resolveGuardRedirect('/history', baseState())).toBeNull();
    expect(resolveGuardRedirect('/notifications', baseState())).toBeNull();
    expect(resolveGuardRedirect('/settings', baseState())).toBeNull();
  });

  it('redirects /history, /notifications, and /settings back to /auth when session is locked', () => {
    const locked = baseState({ isAuthenticated: false });
    expect(resolveGuardRedirect('/history', locked)).toBe('/auth');
    expect(resolveGuardRedirect('/notifications', locked)).toBe('/auth');
    expect(resolveGuardRedirect('/settings', locked)).toBe('/auth');
  });
});
