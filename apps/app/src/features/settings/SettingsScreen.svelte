<script lang="ts">
  import { onMount } from 'svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    cloudLogin,
    cloudLogout,
    cloudRegister,
    deleteAllData,
    exportUserData,
    getCrisisAuditLogs,
    getDataOwnershipSummary,
    isTauriRuntime,
    saveResearchConsent,
    setTonePreference,
    updateProcessingPreference,
    type CrisisAuditEntry,
    type DataOwnershipSummary,
    type ProcessingPreference,
    type TonePreference,
  } from '../../lib/tauri/client';

  let mode = $state<'login' | 'register'>('login');
  let email = $state('');
  let password = $state('');
  let deviceName = $state(isTauriRuntime() ? 'MoodVoice Desktop' : 'Web Preview');
  let apiUrl = $state(appStore.syncStatus.cloudApiUrl || 'http://localhost:8085');
  let busy = $state(false);
  let feedback = $state<string | null>(null);
  let errorMsg = $state<string | null>(null);

  let summary = $state<DataOwnershipSummary | null>(null);
  let audits = $state<CrisisAuditEntry[]>([]);
  let exportPreview = $state<{ filename: string; content: string } | null>(null);
  let confirmDeleteStep = $state(false);
  let deleteConfirmInput = $state('');

  async function loadPrivacyData() {
    const [sum, logs] = await Promise.all([
      getDataOwnershipSummary(),
      getCrisisAuditLogs(90),
    ]);
    summary = sum;
    audits = logs;
  }

  onMount(async () => {
    await Promise.all([appStore.refreshSyncStatus(), loadPrivacyData()]);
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
      await loadPrivacyData();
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
      await loadPrivacyData();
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
    await loadPrivacyData();
    if (appStore.syncStatus.lastError) {
      errorMsg = appStore.syncStatus.lastError;
    } else if (appStore.syncStatus.isOnline) {
      feedback = 'All queued check-ins and consents synced cleanly.';
    } else {
      feedback = 'Currently offline — changes stay safely queued in SQLCipher.';
    }
  }

  async function handleTonePrefChange(pref: TonePreference) {
    const boot = await setTonePreference(pref);
    appStore.applyBootState(boot);
    await loadPrivacyData();
    feedback = `Tone preference updated to "${pref}". Note: clinical safety escalation remains active during crisis.`;
  }

  async function handleProcessingPrefChange(pref: ProcessingPreference) {
    const boot = await updateProcessingPreference(pref);
    appStore.applyBootState(boot);
    await loadPrivacyData();
    feedback =
      pref === 'edge'
        ? 'Switched to 100% On-Device Edge voice processing (BIPA consent recorded).'
        : 'Switched to Encrypted Cloud SER processing (audio wiped in RAM, BIPA consent recorded).';
  }

  async function handleResearchToggle(optIn: boolean) {
    const boot = await saveResearchConsent(optIn);
    appStore.applyBootState(boot);
    await loadPrivacyData();
    feedback = optIn
      ? 'Opted in to anonymized research contribution (zero PII).'
      : 'Withdrawn from research contribution immediately.';
  }

  async function handleExport(format: 'csv' | 'json' | 'report') {
    const bundle = await exportUserData(format);
    exportPreview = { filename: bundle.filename, content: bundle.content };
    // Trigger browser/WebView file download immediately
    const blob = new Blob([bundle.content], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = bundle.filename;
    a.click();
    URL.revokeObjectURL(url);
    feedback = `Exported ${bundle.filename} (${bundle.content.length} bytes). Raw voice audio is never stored or exported.`;
  }

  async function handleDeleteAll() {
    if (deleteConfirmInput.trim().toUpperCase() !== 'DELETE') return;
    busy = true;
    errorMsg = null;
    try {
      const res = await deleteAllData();
      feedback = res.message;
      confirmDeleteStep = false;
      deleteConfirmInput = '';
      await appStore.refresh();
    } catch (err) {
      errorMsg = err instanceof Error ? err.message : String(err);
    } finally {
      busy = false;
    }
  }
</script>

<section class="mv-dashboard" aria-labelledby="settings-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="settings-heading">Data Ownership, Privacy &amp; Sync</h1>
        <p class="mv-muted">
          You own 100% of your emotional data. Export, change consent, inspect audit logs, sync
          across devices, or erase everything at any time.
        </p>
      </div>
      <ds-badge type={appStore.isOffline ? 'warning' : 'success'}>
        {appStore.isOffline ? 'Offline' : 'Cloud Reachable'}
      </ds-badge>
    </div>
  </header>

  {#if feedback}
    <ds-alert type="success" live>{feedback}</ds-alert>
  {/if}
  {#if errorMsg}
    <ds-alert type="error" live>{errorMsg}</ds-alert>
  {/if}

  {#if summary}
    <section class="mv-card" aria-labelledby="data-dashboard-heading">
      <div class="mv-section-header">
        <h2 id="data-dashboard-heading">Your Vault Snapshot</h2>
        <ds-badge type="success">SQLCipher AES-256</ds-badge>
      </div>
      <div class="mv-stat-grid">
        <div class="mv-stat-tile">
          <span class="mv-muted">Voice Check-Ins</span>
          <strong>{summary.totalCheckIns}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Consent Records</span>
          <strong>{summary.totalConsents}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Trusted Contacts</span>
          <strong>{summary.trustedContactsCount} / 5</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Crisis Audit (90d)</span>
          <strong>{summary.crisisAuditCount}</strong>
        </div>
      </div>

      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => appStore.navigate('/crisis')}
        >
          Manage Trusted Circle ({summary.trustedContactsCount})
        </button>
      </div>
    </section>

    <section class="mv-card" aria-labelledby="preferences-heading">
      <h2 id="preferences-heading">Tone &amp; Processing Controls</h2>

      <div class="mv-pref-row">
        <div>
          <strong>Communication Tone Preference (Story 3.9)</strong>
          <p class="mv-muted">
            Auto adapts tone to your Readiness Score. Crisis safety escalation always activates
            Clinical clarity when needed.
          </p>
        </div>
        <div class="mv-controls" role="group" aria-label="Tone preference">
          {#each ['auto', 'standard', 'neutral', 'clinical'] as pref}
            <button
              type="button"
              class="mv-btn mv-touch-target mv-capitalize"
              class:mv-btn--active={summary.tonePreference === pref}
              onclick={() => handleTonePrefChange(pref as TonePreference)}
            >
              {pref}
            </button>
          {/each}
        </div>
      </div>

      <div class="mv-pref-row">
        <div>
          <strong>Voice Analysis Processing Mode (Story 5.4 / BIPA)</strong>
          <p class="mv-muted">
            Edge keeps audio 100% on-device. Cloud uses encrypted RAM-only analysis with zero-loss
            Edge fallback.
          </p>
        </div>
        <div class="mv-controls" role="group" aria-label="Processing mode">
          <button
            type="button"
            class="mv-btn mv-touch-target"
            class:mv-btn--active={summary.processingPreference === 'edge'}
            onclick={() => handleProcessingPrefChange('edge')}
          >
            Edge (On-Device)
          </button>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            class:mv-btn--active={summary.processingPreference === 'cloud'}
            onclick={() => handleProcessingPrefChange('cloud')}
          >
            Cloud (RAM-Only)
          </button>
        </div>
      </div>

      <div class="mv-pref-row">
        <div>
          <strong>Anonymized Research Contribution (Story 5.5)</strong>
          <p class="mv-muted">
            Current status:
            <strong>{summary.researchOptedIn ? 'Opted In (Zero PII)' : 'Opted Out'}</strong>
          </p>
        </div>
        <div class="mv-controls">
          <button
            type="button"
            class="mv-btn mv-touch-target"
            onclick={() => handleResearchToggle(!summary!.researchOptedIn)}
          >
            {summary.researchOptedIn ? 'Withdraw Research Consent' : 'Opt In to Research'}
          </button>
        </div>
      </div>
    </section>

    <section class="mv-card" aria-labelledby="export-heading">
      <h2 id="export-heading">Portable Data Export (Story 5.2)</h2>
      <p class="mv-muted">
        Download your check-ins, insights, and consent history anytime. Raw voice audio is never
        stored (NFR10).
      </p>
      <div class="mv-button-row">
        <button type="button" class="mv-btn mv-touch-target" onclick={() => handleExport('csv')}>
          Export CSV
        </button>
        <button type="button" class="mv-btn mv-touch-target" onclick={() => handleExport('json')}>
          Export JSON
        </button>
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => handleExport('report')}
        >
          Export Wellness Report (.md)
        </button>
      </div>
      {#if exportPreview}
        <details>
          <summary class="mv-muted">Preview {exportPreview.filename}</summary>
          <pre class="mv-export-preview">{exportPreview.content.slice(0, 1200)}</pre>
        </details>
      {/if}
    </section>
  {/if}

  <section class="mv-card" aria-labelledby="sync-card-heading">
    <div class="mv-section-header">
      <h2 id="sync-card-heading">Cross-Device Cloud Sync</h2>
      <span class="mv-muted">
        Pending queue: <strong>{appStore.syncStatus.pendingCount}</strong>
      </span>
    </div>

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

  <section class="mv-card" aria-labelledby="audit-heading">
    <div class="mv-section-header">
      <h2 id="audit-heading">90-Day Crisis Safety Audit Log (Story 5.7)</h2>
      <ds-badge type="info">{audits.length} event(s)</ds-badge>
    </div>
    {#if audits.length === 0}
      <p class="mv-muted">No crisis safety events recorded in the last 90 days.</p>
    {:else}
      <ul class="mv-history-list">
        {#each audits as entry (entry.id)}
          <li class="mv-history-item">
            <div>
              <strong class="mv-capitalize">{entry.eventType.replaceAll('_', ' ')}</strong>
              <div class="mv-muted">{entry.details}</div>
              <div class="mv-muted">{new Date(entry.timestamp).toLocaleString()}</div>
            </div>
            <ds-badge type={entry.severity === 'none' ? 'info' : 'warning'}>
              {entry.severity}
            </ds-badge>
          </li>
        {/each}
      </ul>
    {/if}
  </section>

  <section class="mv-card mv-danger-zone" aria-labelledby="delete-heading">
    <h2 id="delete-heading">Delete All My Data (Story 5.3 — GDPR / BIPA Erasure)</h2>
    <p class="mv-muted">
      Permanently wipes all check-ins, consents, Trusted Circle contacts, audit logs, local PIN
      profile, and synced cloud account records. Offline crisis hotlines remain accessible.
    </p>
    {#if !confirmDeleteStep}
      <div>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => (confirmDeleteStep = true)}
        >
          Request Full Data Deletion…
        </button>
      </div>
    {:else}
      <div class="mv-form">
        <label class="mv-field">
          <span>Type <strong>DELETE</strong> to permanently erase all local &amp; cloud data</span>
          <input type="text" bind:value={deleteConfirmInput} placeholder="DELETE" />
        </label>
        <div class="mv-button-row">
          <button
            type="button"
            class="mv-btn mv-btn--primary mv-touch-target"
            disabled={busy || deleteConfirmInput.trim().toUpperCase() !== 'DELETE'}
            onclick={handleDeleteAll}
          >
            {busy ? 'Erasing…' : 'Permanently Delete Everything'}
          </button>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            onclick={() => {
              confirmDeleteStep = false;
              deleteConfirmInput = '';
            }}
          >
            Cancel
          </button>
        </div>
      </div>
    {/if}
  </section>
</section>

<style>
  .mv-stat-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
    gap: 0.75rem;
  }

  .mv-stat-tile {
    padding: 0.85rem;
    border-radius: 12px;
    background: var(--mv-bg-surface);
    border: 1px solid var(--mv-border-subtle);
    display: flex;
    flex-direction: column;
    gap: 0.25rem;
  }

  .mv-stat-tile strong {
    font-size: 1.15rem;
  }

  .mv-pref-row {
    display: flex;
    flex-direction: column;
    gap: 0.65rem;
    padding: 0.75rem 0;
    border-bottom: 1px solid var(--mv-border-subtle);
  }

  .mv-pref-row:last-child {
    border-bottom: 0;
  }

  .mv-sync-meta {
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
  }

  .mv-sync-meta p {
    margin: 0;
  }

  .mv-export-preview {
    margin: 0.5rem 0 0;
    padding: 0.75rem;
    border-radius: 10px;
    background: var(--mv-bg-surface);
    overflow-x: auto;
    font-size: 0.8rem;
  }

  .mv-danger-zone {
    border: 1px solid var(--ds-color-error-base, #e57373);
  }
</style>
