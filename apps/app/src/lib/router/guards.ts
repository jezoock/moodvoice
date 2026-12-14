import type { AppBootstrapState } from '../tauri/client';

export type AppRoute =
  | '/'
  | '/auth/setup'
  | '/auth'
  | '/onboarding'
  | '/consent'
  | '/consent/research'
  | '/trusted-circle/setup'
  | '/onboarding/disclaimers'
  | '/onboarding/first-check-in'
  | '/check-in'
  | '/history'
  | '/notifications'
  | '/settings'
  | '/crisis';

/**
 * Pure declarative route guard mirroring MoodVoice's compliance funnel
 * (Auth -> Onboarding -> BIPA Consent -> Research Consent -> Trusted Circle ->
 *  Disclaimers -> First Check-In -> Home).
 * `/crisis` is ALWAYS unconditionally accessible (FR22).
 */
export function resolveGuardRedirect(
  requestedPath: AppRoute,
  state: AppBootstrapState,
): AppRoute | null {
  if (requestedPath === '/crisis') return null;
  if (requestedPath === '/auth/setup') return null;

  if (!state.hasProfile) return '/auth/setup';
  if (!state.isAuthenticated) {
    return requestedPath === '/auth' ? null : '/auth';
  }
  if (!state.hasCompletedOnboarding) {
    return requestedPath === '/onboarding' ? null : '/onboarding';
  }
  if (!state.hasBiometricConsent) {
    return requestedPath === '/consent' ? null : '/consent';
  }
  if (!state.hasResearchConsentChoice) {
    return requestedPath === '/consent/research' ? null : '/consent/research';
  }
  if (!state.hasTrustedCircleSetup) {
    return requestedPath === '/trusted-circle/setup' ? null : '/trusted-circle/setup';
  }
  if (!state.hasAcknowledgedDisclaimers) {
    return requestedPath === '/onboarding/disclaimers' ? null : '/onboarding/disclaimers';
  }
  if (!state.hasCompletedFirstCheckIn) {
    return requestedPath === '/onboarding/first-check-in' ? null : '/onboarding/first-check-in';
  }

  return null;
}
