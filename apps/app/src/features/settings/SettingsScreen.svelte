<script lang="ts">
  import { onMount } from 'svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    cloudLogin,
    cloudLogout,
    cloudRegister,
    isTauriRuntime,
  } from '../../lib/tauri/client';

  let mode = $state<'login' | 'register'>('login');
  let email = $state('');
  let password = $state('');
  let deviceName = $state(isTauriRuntime() ? 'MoodVoice Desktop' : 'Web Preview');
  let apiUrl = $state(appStore.syncStatus.cloudApiUrl || 'http://localhost:8085');
  let busy = $state(false);
  let feedback = $state<string | null>(null);
  let errorMsg = $state<string | null>(null);

  onMount(() => {
    appStore.refreshSyncStatus();
  });

  async function submitAuth(e: SubmitEvent) {
    e.preventDefault();
    busy = true;
    errorMsg = null;
    feedback = null;
    try {
      const status =
        mode === 'register'
          ? await cloudRegister(email, password, deviceName, apiUrl)
          : await cloudLogin(email, password, deviceName, apiUrl);
      appStore.applySyncStatus(status);
      await appStore.refresh();
      password = '';
      feedback =
        mode === 'register'
          ? 'Cloud sync account created and initial sync completed.'
          : 'Signed in and synced check-ins across devices.';
    } catch (err) {
      errorMsg = err instanceof Error ? err.message : String(err);
    } finally {
      busy = false;
    }
  }

  async function handleLogout() {
    busy = true;
    errorMsg = null;
    feedback = null;
    try {
      const status = await cloudLogout();
      appStore.applySyncStatus(status);
      feedback = 'Signed out of cloud sync. Your encrypted local SQLCipher data remains intact.';
    } catch (err) {
      errorMsg = err instanceof Error ? err.message : String(err);
    } finally {
      busy = false;
    }
  }

  async function handleSyncNow() {
    feedback = null;
    errorMsg = null;
    await appStore.syncNow();
    if (appStore.syncStatus.lastError) {
      errorMsg = appStore.syncStatus.lastError;
    } else if (appStore.syncStatus.isOnline) {
      feedback = 'All queued check-ins and consents synced cleanly.';
    } else {
      feedback = 'Currently offline — changes stay safely queued in SQLCipher.';
    }
  }
</script>

<section class="mv-dashboard" aria-labelledby="settings-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="settings-heading">Cross-Device Sync &amp; Privacy</h1>
        <p class="mv-muted">
          MoodVoice works 100% offline first. Connect your optional MoodVoice Cloud account to keep
          check-ins, consents, and preferences synchronized across iOS, Android, and Desktop.
        </p>
      </div>
      <ds-badge type={appStore.isOffline ? 'warning' : 'success'}>
        {appStore.isOffline ? 'Offline' : 'Cloud Reachable'}
      </ds-badge>
    </div>
  </header>

  <section class="mv-card" aria-labelledby="sync-card-heading">
    <div class="mv-section-header">
      <h2 id="sync-card-heading">Sync Status</h2>
      <span class="mv-muted">
        Pending queue: <strong>{appStore.syncStatus.pendingCount}</strong>
      </span>
    </div>

    {#if feedback}
      <ds-alert type="success" live>{feedback}</ds-alert>
    {/if}
    {#if errorMsg}
      <ds-alert type="error" live>{errorMsg}</ds-alert>
    {/if}

    {#if appStore.syncStatus.isSignedIn}
      <div class="mv-sync-meta">
        <p><strong>Account:</strong> {appStore.syncStatus.cloudEmail}</p>
        <p><strong>Server:</strong> <code>{appStore.syncStatus.cloudApiUrl}</code></p>
        <p>
          <strong>Last synced:</strong>
          {appStore.syncStatus.lastSyncedAt
            ? new Date(appStore.syncStatus.lastSyncedAt).toLocaleString()
            : 'Pending initial sync'}
        </p>
        <p class="mv-muted">
          Merge strategy: check-ins are append-only by UUID (zero data loss); preferences use
          server-wins timestamps. Access JWTs auto-rotate every 60 minutes (NFR12).
        </p>
      </div>

      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          disabled={appStore.isSyncing || busy}
          onclick={handleSyncNow}
        >
          {appStore.isSyncing ? 'Syncing…' : 'Sync Now'}
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          disabled={busy}
          onclick={handleLogout}
        >
          Sign Out of Cloud Sync
        </button>
      </div>
    {:else}
      <div class="mv-controls" role="group" aria-label="Account mode">
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={mode === 'login'}
          onclick={() => (mode = 'login')}
        >
          Sign In
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={mode === 'register'}
          onclick={() => (mode = 'register')}
        >
          Create Cloud Account
        </button>
      </div>

      <form class="mv-form" onsubmit={submitAuth}>
        <div class="mv-form-row">
          <label class="mv-field">
            <span>Email</span>
            <input type="email" required bind:value={email} placeholder="you@example.com" />
          </label>
          <label class="mv-field">
            <span>Password (min. 8 characters)</span>
            <input
              type="password"
              required
              minlength="8"
              bind:value={password}
              placeholder="••••••••"
            />
          </label>
        </div>

        <div class="mv-form-row">
          <label class="mv-field">
            <span>Device Name</span>
            <input type="text" required bind:value={deviceName} placeholder="MacBook / iPhone" />
          </label>
          <label class="mv-field">
            <span>Cloud API Endpoint</span>
            <input type="url" required bind:value={apiUrl} placeholder="http://localhost:8085" />
          </label>
        </div>

        <div class="mv-button-row">
          <button
            type="submit"
            class="mv-btn mv-btn--primary mv-touch-target"
            disabled={busy}
          >
            {busy
              ? 'Connecting…'
              : mode === 'register'
                ? 'Create Account & Sync Devices'
                : 'Sign In & Sync Devices'}
          </button>
        </div>
      </form>
    {/if}
  </section>

  <section class="mv-card" aria-labelledby="security-summary-heading">
    <h2 id="security-summary-heading">Local Encryption &amp; Privacy Guarantees</h2>
    <ul class="mv-bullet-list">
      <li>
        <strong>Voice Privacy (NFR10):</strong> Raw audio never touches disk and is zeroized in RAM
        immediately after analysis.
      </li>
      <li>
        <strong>Local Vault (NFR8):</strong> SQLCipher AES-256 database keyed via OS
        Keychain/Keystore/Keyring.
      </li>
      <li>
        <strong>Trusted Circle Isolation (NFR13):</strong> Emergency contacts encrypted with an
        independent AES-256-GCM key and always accessible offline.
      </li>
      <li>
        <strong>Voice Processing Preference:</strong>
        <span class="mv-capitalize">{appStore.boot?.processingPreference ?? 'edge'}</span>
      </li>
    </ul>
  </section>
</section>

<style>
  .mv-sync-meta {
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
  }

  .mv-sync-meta p {
    margin: 0;
  }
</style>
