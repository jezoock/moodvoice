<script lang="ts">
  import { listen } from '@tauri-apps/api/event';
  import { onMount } from 'svelte';
  import AuthSetupScreen from './features/auth/AuthSetupScreen.svelte';
  import AuthUnlockScreen from './features/auth/AuthUnlockScreen.svelte';
  import VoiceCheckInScreen from './features/check-in/VoiceCheckInScreen.svelte';
  import BiometricConsentScreen from './features/consent/BiometricConsentScreen.svelte';
  import ResearchConsentScreen from './features/consent/ResearchConsentScreen.svelte';
  import CrisisScreen from './features/crisis/CrisisScreen.svelte';
  import DisclaimersScreen from './features/disclaimers/DisclaimersScreen.svelte';
  import HistoryScreen from './features/history/HistoryScreen.svelte';
  import HomeScreen from './features/home/HomeScreen.svelte';
  import NotificationsScreen from './features/notifications/NotificationsScreen.svelte';
  import OnboardingScreen from './features/onboarding/OnboardingScreen.svelte';
  import SettingsScreen from './features/settings/SettingsScreen.svelte';
  import TrustedCircleSetupScreen from './features/trusted-circle/TrustedCircleSetupScreen.svelte';
  import type { AppRoute } from './lib/router/guards';
  import { appStore } from './lib/stores/app.svelte';
  import { isTauriRuntime, type ToneLevel } from './lib/tauri/client';

  let showOfflineDetails = $state(false);

  $effect(() => {
    document.documentElement.dataset.theme = appStore.theme;
    document.documentElement.dataset.tone =
      appStore.effectiveRoute === '/crisis' ? 'clinical' : appStore.activeTone;
  });

  function resolveDeepLink(raw: string): AppRoute | null {
    const cleaned = raw.replace(/^moodvoice:\/\//, '/').replace(/^#\/?/, '/');
    if (cleaned.startsWith('/check-in')) return '/check-in';
    if (cleaned.startsWith('/crisis')) return '/crisis';
    if (cleaned.startsWith('/history')) return '/history';
    if (cleaned.startsWith('/notifications')) return '/notifications';
    if (cleaned.startsWith('/settings')) return '/settings';
    if (cleaned === '/dashboard' || cleaned === '/') return '/';
    return null;
  }

  onMount(() => {
    appStore.init().then(() => {
      if (window.location.hash) {
        const target = resolveDeepLink(window.location.hash);
        if (target) appStore.navigate(target);
      }
    });

    const onOnline = () => {
      appStore.handleNetworkChange(true);
    };
    const onOffline = () => {
      appStore.handleNetworkChange(false);
    };
    const onHashChange = () => {
      const target = resolveDeepLink(window.location.hash);
      if (target) appStore.navigate(target);
    };

    window.addEventListener('online', onOnline);
    window.addEventListener('offline', onOffline);
    window.addEventListener('hashchange', onHashChange);

    let unlistenTray: (() => void) | null = null;
    if (isTauriRuntime()) {
      listen<string>('moodvoice://navigate', event => {
        const target = resolveDeepLink(event.payload);
        if (target) appStore.navigate(target);
      })
        .then(fn => {
          unlistenTray = fn;
        })
        .catch(() => {});
    }

    return () => {
      window.removeEventListener('online', onOnline);
      window.removeEventListener('offline', onOffline);
      window.removeEventListener('hashchange', onHashChange);
      unlistenTray?.();
    };
  });

  const isUnlockedDashboard = $derived(
    Boolean(appStore.boot?.isAuthenticated && appStore.boot?.hasCompletedFirstCheckIn),
  );

  const syncPillLabel = $derived.by(() => {
    if (appStore.isSyncing) return 'Syncing…';
    if (appStore.isOffline) {
      return appStore.syncStatus.pendingCount > 0
        ? `Offline · ${appStore.syncStatus.pendingCount} queued`
        : 'Offline Mode';
    }
    if (appStore.syncStatus.isSignedIn) {
      return appStore.syncStatus.pendingCount > 0
        ? `Online · ${appStore.syncStatus.pendingCount} pending`
        : 'Synced';
    }
    return 'Local Vault';
  });
</script>

<div class="mv-app-frame">
  <header class="mv-topbar">
    <div class="mv-topbar__left">
      <button type="button" class="mv-brand-btn" onclick={() => appStore.navigate('/')}>
        MoodVoice
      </button>
      <ds-badge type="info">{isTauriRuntime() ? 'Tauri 2' : 'Web Preview'}</ds-badge>
      <button
        type="button"
        class="mv-status-pill"
        class:mv-status-pill--offline={appStore.isOffline}
        aria-expanded={showOfflineDetails}
        onclick={() => (showOfflineDetails = !showOfflineDetails)}
      >
        <span class="mv-status-dot" aria-hidden="true"></span>
        {syncPillLabel}
      </button>
    </div>

    <div class="mv-topbar__right">
      <button
        type="button"
        class="mv-btn mv-touch-target"
        aria-label="Toggle dark or light theme"
        onclick={() => appStore.toggleTheme()}
      >
        {appStore.theme === 'dark' ? 'Light' : 'Dark'}
      </button>

      {#if isUnlockedDashboard}
        <select
          class="mv-tone-select mv-touch-target"
          aria-label="Adaptive tone preview"
          value={appStore.toneOverride ?? 'auto'}
          onchange={e => {
            const v = (e.currentTarget as HTMLSelectElement).value;
            appStore.setToneOverride(v === 'auto' ? null : (v as ToneLevel));
          }}
        >
          <option value="auto">Tone: Auto ({appStore.boot?.activeTone ?? 'standard'})</option>
          <option value="standard">Tone: Standard</option>
          <option value="neutral">Tone: Neutral</option>
          <option value="clinical">Tone: Clinical</option>
        </select>

        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => appStore.lock()}
        >
          Lock
        </button>
      {/if}

      <mv-crisis-dock
        compact
        elevated={appStore.activeTone === 'clinical' || appStore.effectiveRoute === '/crisis'}
        oncrisisOpen={() => appStore.navigate('/crisis')}
      ></mv-crisis-dock>
    </div>
  </header>

  {#if showOfflineDetails}
    <aside class="mv-offline-drawer" aria-label="Connectivity and feature availability">
      <div class="mv-offline-drawer__inner mv-surface">
        <div class="mv-section-header">
          <strong>
            {appStore.isOffline ? 'Offline Mode — Graceful Degradation' : 'Connectivity & Sync Status'}
          </strong>
          <button
            type="button"
            class="mv-btn"
            onclick={() => (showOfflineDetails = false)}
          >
            Close
          </button>
        </div>
        <ul class="mv-bullet-list">
          <li>
            <strong>Voice check-ins:</strong>
            {appStore.isOffline
              ? 'Edge on-device processing active (cloud SER unavailable).'
              : 'Edge & Cloud processing available per your consent.'}
          </li>
          <li>
            <strong>Cross-device sync:</strong>
            {appStore.isOffline
              ? `${appStore.syncStatus.pendingCount} item(s) queued safely in SQLCipher until online.`
              : appStore.syncStatus.isSignedIn
                ? `Connected as ${appStore.syncStatus.cloudEmail}.`
                : 'Local-only mode. Sign in under Settings to sync across devices.'}
          </li>
          <li>
            <strong>Trusted Circle &amp; Crisis hotlines:</strong>
            {appStore.isOffline
              ? 'Manual 1-tap Call & SMS always available offline; automatic alerts require connectivity.'
              : 'Full offline cache + online updates active.'}
          </li>
          <li>
            <strong>Pattern insights:</strong>
            {appStore.isOffline
              ? 'Cached local insights shown; new cloud analysis resumes online.'
              : 'Up to date.'}
          </li>
        </ul>
      </div>
    </aside>
  {/if}

  <div class="mv-workspace" class:mv-workspace--with-nav={isUnlockedDashboard}>
    {#if isUnlockedDashboard}
      <nav class="mv-nav" aria-label="Primary navigation">
        <button
          type="button"
          class="mv-nav__item mv-touch-target"
          class:mv-nav__item--active={appStore.effectiveRoute === '/'}
          onclick={() => appStore.navigate('/')}
        >
          Home
        </button>
        <button
          type="button"
          class="mv-nav__item mv-touch-target"
          class:mv-nav__item--active={appStore.effectiveRoute === '/check-in'}
          onclick={() => appStore.navigate('/check-in')}
        >
          Check-In
        </button>
        <button
          type="button"
          class="mv-nav__item mv-touch-target"
          class:mv-nav__item--active={appStore.effectiveRoute === '/history'}
          onclick={() => appStore.navigate('/history')}
        >
          Insights
        </button>
        <button
          type="button"
          class="mv-nav__item mv-touch-target"
          class:mv-nav__item--active={appStore.effectiveRoute === '/notifications'}
          onclick={() => appStore.navigate('/notifications')}
        >
          Alerts
        </button>
        <button
          type="button"
          class="mv-nav__item mv-touch-target"
          class:mv-nav__item--active={appStore.effectiveRoute === '/settings'}
          onclick={() => appStore.navigate('/settings')}
        >
          Privacy
        </button>
        <button
          type="button"
          class="mv-nav__item mv-touch-target"
          class:mv-nav__item--active={appStore.effectiveRoute === '/crisis'}
          onclick={() => appStore.navigate('/crisis')}
        >
          Support
        </button>
      </nav>
    {/if}

    <main class="mv-main">
      {#if appStore.error}
        <ds-alert type="error" live>{appStore.error}</ds-alert>
      {/if}

      {#if appStore.loading}
        <div class="mv-surface mv-loading-card">Unlocking MoodVoice…</div>
      {:else if appStore.effectiveRoute === '/crisis'}
        <CrisisScreen />
      {:else if appStore.effectiveRoute === '/auth/setup'}
        <AuthSetupScreen />
      {:else if appStore.effectiveRoute === '/auth'}
        <AuthUnlockScreen />
      {:else if appStore.effectiveRoute === '/onboarding'}
        <OnboardingScreen />
      {:else if appStore.effectiveRoute === '/consent'}
        <BiometricConsentScreen />
      {:else if appStore.effectiveRoute === '/consent/research'}
        <ResearchConsentScreen />
      {:else if appStore.effectiveRoute === '/trusted-circle/setup'}
        <TrustedCircleSetupScreen />
      {:else if appStore.effectiveRoute === '/onboarding/disclaimers'}
        <DisclaimersScreen />
      {:else if appStore.effectiveRoute === '/onboarding/first-check-in'}
        <VoiceCheckInScreen isFirstCheckIn={true} />
      {:else if appStore.effectiveRoute === '/check-in'}
        <VoiceCheckInScreen />
      {:else if appStore.effectiveRoute === '/history'}
        <HistoryScreen />
      {:else if appStore.effectiveRoute === '/notifications'}
        <NotificationsScreen />
      {:else if appStore.effectiveRoute === '/settings'}
        <SettingsScreen />
      {:else}
        <HomeScreen />
      {/if}
    </main>
  </div>
</div>

<style>
  .mv-app-frame {
    min-height: 100dvh;
    display: flex;
    flex-direction: column;
    padding-top: var(--mv-safe-top, 0px);
    padding-bottom: var(--mv-safe-bottom, 0px);
  }

  .mv-topbar {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    gap: 0.75rem;
    padding: 0.875rem 1.25rem;
    border-bottom: 1px solid var(--mv-border-subtle);
    background: var(--mv-bg-surface);
  }

  .mv-topbar__left,
  .mv-topbar__right {
    display: flex;
    align-items: center;
    gap: 0.625rem;
    flex-wrap: wrap;
  }

  .mv-brand-btn {
    background: none;
    border: 0;
    padding: 0;
    font-size: 1.35rem;
    font-weight: 600;
    color: var(--mv-text-primary);
    cursor: pointer;
  }

  .mv-status-pill {
    display: inline-flex;
    align-items: center;
    gap: 0.4rem;
    border-radius: 999px;
    border: 1px solid var(--mv-border-subtle);
    background: var(--mv-bg-card);
    color: var(--mv-text-secondary);
    padding: 0.3rem 0.7rem;
    font-size: 0.8rem;
    font-weight: 500;
    cursor: pointer;
  }

  .mv-status-dot {
    width: 8px;
    height: 8px;
    border-radius: 999px;
    background: var(--ds-color-primary-base);
  }

  .mv-status-pill--offline {
    border-color: var(--ds-color-warning-base, #e0a853);
    color: var(--mv-text-primary);
  }

  .mv-status-pill--offline .mv-status-dot {
    background: var(--ds-color-warning-base, #e0a853);
  }

  .mv-offline-drawer {
    width: 100%;
    max-width: 1040px;
    margin: 0.75rem auto 0;
    padding: 0 1.25rem;
  }

  .mv-offline-drawer__inner {
    padding: 1rem 1.25rem;
    display: flex;
    flex-direction: column;
    gap: 0.75rem;
  }

  .mv-workspace {
    flex: 1;
    width: 100%;
    max-width: 1040px;
    margin: 0 auto;
    padding: 1.5rem 1.25rem 5rem;
    display: grid;
    grid-template-columns: 1fr;
    gap: 1.5rem;
  }

  @media (min-width: 820px) {
    .mv-workspace--with-nav {
      grid-template-columns: 200px 1fr;
      align-items: start;
      padding-bottom: 2rem;
    }
  }

  .mv-nav {
    display: flex;
    gap: 0.35rem;
    position: fixed;
    left: 0;
    right: 0;
    bottom: 0;
    padding: 0.5rem 0.75rem calc(0.5rem + var(--mv-safe-bottom, 0px));
    background: var(--mv-bg-surface);
    border-top: 1px solid var(--mv-border-subtle);
    z-index: 20;
    justify-content: space-around;
  }

  @media (min-width: 820px) {
    .mv-nav {
      position: sticky;
      top: 1.25rem;
      flex-direction: column;
      border-top: 0;
      border: 1px solid var(--mv-border-subtle);
      border-radius: 16px;
      padding: 0.75rem;
      box-shadow: var(--mv-shadow-soft);
    }
  }

  .mv-nav__item {
    border: 1px solid transparent;
    background: transparent;
    color: var(--mv-text-secondary);
    border-radius: 10px;
    padding: 0.55rem 0.85rem;
    font-weight: 500;
    cursor: pointer;
    text-align: left;
  }

  .mv-nav__item--active {
    background: var(--ds-color-primary-base);
    color: #ffffff;
  }

  .mv-main {
    display: flex;
    flex-direction: column;
    gap: 1.25rem;
  }

  .mv-loading-card {
    padding: 2rem;
    text-align: center;
  }

  .mv-tone-select {
    border-radius: 10px;
    padding: 0.45rem 0.75rem;
  }

  :global(.mv-flow-card) {
    max-width: 680px;
    width: 100%;
    margin: 0 auto;
    padding: 1.75rem;
    display: flex;
    flex-direction: column;
    gap: 1.35rem;
  }

  :global(.mv-flow-header) {
    display: flex;
    flex-direction: column;
    gap: 0.5rem;
  }

  :global(.mv-flow-header h1) {
    margin: 0;
    font-size: 1.55rem;
    line-height: 1.25;
  }

  :global(.mv-muted) {
    color: var(--mv-text-secondary);
    margin: 0;
    line-height: 1.5;
  }

  :global(.mv-bullet-list) {
    margin: 0;
    padding-left: 1.25rem;
    display: flex;
    flex-direction: column;
    gap: 0.6rem;
    color: var(--mv-text-primary);
  }

  :global(.mv-flow-actions) {
    display: flex;
    flex-wrap: wrap;
    justify-content: space-between;
    align-items: center;
    gap: 0.75rem;
  }

  :global(.mv-btn) {
    border: 1px solid var(--mv-border-subtle);
    background: var(--mv-bg-card);
    color: var(--mv-text-primary);
    border-radius: 10px;
    padding: 0.6rem 1.1rem;
    cursor: pointer;
    font-weight: 500;
    box-shadow: var(--mv-shadow-soft);
  }

  :global(.mv-btn--primary),
  :global(.mv-btn--active) {
    background: var(--ds-color-primary-base);
    border-color: var(--ds-color-primary-base);
    color: #ffffff;
  }

  :global(.mv-btn:disabled) {
    opacity: 0.5;
    cursor: not-allowed;
  }

  :global(.mv-option-grid) {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
    gap: 0.875rem;
  }

  :global(.mv-option-card) {
    text-align: left;
    padding: 1rem;
    border-radius: 12px;
    border: 2px solid var(--mv-border-subtle);
    background: var(--mv-bg-card);
    color: var(--mv-text-primary);
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
    cursor: pointer;
  }

  :global(.mv-option-card--selected) {
    border-color: var(--ds-color-primary-base);
  }

  :global(.mv-checkbox-row) {
    display: flex;
    gap: 0.75rem;
    align-items: flex-start;
    line-height: 1.45;
    cursor: pointer;
  }

  :global(.mv-checkbox-row input) {
    width: 22px;
    height: 22px;
    margin-top: 2px;
    flex-shrink: 0;
  }

  :global(.mv-step-dots) {
    display: flex;
    gap: 0.5rem;
    justify-content: center;
  }

  :global(.mv-step-dot) {
    width: 10px;
    height: 10px;
    border-radius: 999px;
    background: var(--mv-border-subtle);
  }

  :global(.mv-step-dot--active) {
    width: 26px;
    background: var(--ds-color-primary-base);
  }

  :global(.mv-form),
  :global(.mv-hotline-list),
  :global(.mv-contact-list),
  :global(.mv-history-list),
  :global(.mv-dashboard),
  :global(.mv-results-stage),
  :global(.mv-confirm-box) {
    display: flex;
    flex-direction: column;
    gap: 0.875rem;
  }

  :global(.mv-form-row) {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(190px, 1fr));
    gap: 0.75rem;
  }

  :global(.mv-field) {
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
    font-size: 0.875rem;
  }

  :global(.mv-contact-list),
  :global(.mv-history-list) {
    list-style: none;
    margin: 0;
    padding: 0;
  }

  :global(.mv-contact-item),
  :global(.mv-history-item) {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 0.75rem;
  }

  :global(.mv-history-item) {
    padding: 0.65rem 0;
    border-bottom: 1px solid var(--mv-border-subtle);
  }

  :global(.mv-history-item:last-child) {
    border-bottom: 0;
  }

  :global(.mv-score-pill) {
    font-weight: 600;
    font-variant-numeric: tabular-nums;
    padding: 0.3rem 0.65rem;
    border-radius: 999px;
    background: var(--mv-bg-elevated);
    border: 1px solid var(--mv-border-subtle);
  }

  :global(.mv-hotline-btn) {
    text-align: left;
    padding: 0.875rem 1rem;
    border-radius: 12px;
    border: 1px solid var(--mv-border-subtle);
    background: var(--mv-bg-surface);
    color: var(--mv-text-primary);
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
    cursor: pointer;
  }

  :global(.mv-capture-stage) {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 1.5rem;
    padding: 1rem 0;
  }

  :global(.mv-chip-grid) {
    display: flex;
    flex-wrap: wrap;
    gap: 0.5rem;
  }

  :global(.mv-chip) {
    border: 1px solid var(--mv-border-subtle);
    background: var(--mv-bg-surface);
    color: var(--mv-text-primary);
    border-radius: 999px;
    padding: 0.45rem 0.9rem;
    text-transform: capitalize;
    cursor: pointer;
  }

  :global(.mv-chip--selected) {
    background: var(--ds-color-primary-base);
    border-color: var(--ds-color-primary-base);
    color: #ffffff;
  }

  :global(.mv-hero) {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
    align-items: center;
    gap: 1.5rem;
    padding: 1.75rem;
  }

  :global(.mv-hero-actions) {
    display: flex;
    flex-direction: column;
    gap: 0.85rem;
  }

  :global(.mv-hero-actions h1),
  :global(.mv-section-header h2) {
    margin: 0;
  }

  :global(.mv-button-row),
  :global(.mv-section-header),
  :global(.mv-controls) {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    gap: 0.65rem;
  }

  :global(.mv-button-row),
  :global(.mv-controls) {
    justify-content: flex-start;
  }

  :global(.mv-capitalize) {
    text-transform: capitalize;
  }
</style>
