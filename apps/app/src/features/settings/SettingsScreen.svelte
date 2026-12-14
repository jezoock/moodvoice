<script lang="ts">
  import { onMount } from 'svelte';
  import { i18n, t, toneLabel } from '../../lib/i18n/index.svelte';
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
    feedback = t('settings.exportedMsg', {
      filename: bundle.filename,
      bytes: bundle.content.length,
    });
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
        <h1 id="settings-heading">{t('settings.title')}</h1>
        <p class="mv-muted">{t('settings.desc')}</p>
      </div>
      <ds-badge type={appStore.isOffline ? 'warning' : 'success'}>
        {appStore.isOffline ? t('settings.offlineBadge') : t('settings.onlineBadge')}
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
        <h2 id="data-dashboard-heading">{t('settings.vaultHeading')}</h2>
        <ds-badge type="success">SQLCipher AES-256</ds-badge>
      </div>
      <div class="mv-stat-grid">
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('settings.statCheckIns')}</span>
          <strong>{summary.totalCheckIns}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('settings.statConsents')}</span>
          <strong>{summary.totalConsents}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('settings.statTrusted')}</span>
          <strong>{summary.trustedContactsCount} / 5</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('settings.statAudit')}</span>
          <strong>{summary.crisisAuditCount}</strong>
        </div>
      </div>

      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => appStore.navigate('/crisis')}
        >
          {t('settings.manageTrusted', { count: summary.trustedContactsCount })}
        </button>
      </div>
    </section>

    <section class="mv-card" aria-labelledby="preferences-heading">
      <h2 id="preferences-heading">{t('settings.prefsHeading')}</h2>

      <div class="mv-pref-row">
        <div>
          <strong>{t('settings.langTitle')}</strong>
          <p class="mv-muted">{t('settings.langDesc')}</p>
        </div>
        <div class="mv-controls" role="group" aria-label={t('settings.langTitle')}>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            class:mv-btn--active={i18n.locale === 'fr'}
            onclick={() => i18n.setLocale('fr')}
          >
            Français
          </button>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            class:mv-btn--active={i18n.locale === 'en'}
            onclick={() => i18n.setLocale('en')}
          >
            English
          </button>
        </div>
      </div>

      <div class="mv-pref-row">
        <div>
          <strong>{t('settings.toneTitle')}</strong>
          <p class="mv-muted">{t('settings.toneDesc')}</p>
        </div>
        <div class="mv-controls" role="group" aria-label={t('settings.toneTitle')}>
          {#each ['auto', 'standard', 'neutral', 'clinical'] as pref}
            <button
              type="button"
              class="mv-btn mv-touch-target mv-capitalize"
              class:mv-btn--active={summary.tonePreference === pref}
              onclick={() => handleTonePrefChange(pref as TonePreference)}
            >
              {toneLabel(pref as TonePreference)}
            </button>
          {/each}
        </div>
      </div>

      <div class="mv-pref-row">
        <div>
          <strong>{t('settings.processingTitle')}</strong>
          <p class="mv-muted">{t('settings.processingDesc')}</p>
        </div>
        <div class="mv-controls" role="group" aria-label={t('settings.processingTitle')}>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            class:mv-btn--active={summary.processingPreference === 'edge'}
            onclick={() => handleProcessingPrefChange('edge')}
          >
            {t('settings.edgeBtn')}
          </button>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            class:mv-btn--active={summary.processingPreference === 'cloud'}
            onclick={() => handleProcessingPrefChange('cloud')}
          >
            {t('settings.cloudBtn')}
          </button>
        </div>
      </div>

      <div class="mv-pref-row">
        <div>
          <strong>{t('settings.researchTitle')}</strong>
          <p class="mv-muted">
            {t('settings.researchStatus')}
            <strong>{summary.researchOptedIn ? t('settings.researchIn') : t('settings.researchOut')}</strong>
          </p>
        </div>
        <div class="mv-controls">
          <button
            type="button"
            class="mv-btn mv-touch-target"
            onclick={() => handleResearchToggle(!summary!.researchOptedIn)}
          >
            {summary.researchOptedIn ? t('settings.researchWithdraw') : t('settings.researchOptIn')}
          </button>
        </div>
      </div>
    </section>

    <section class="mv-card" aria-labelledby="export-heading">
      <h2 id="export-heading">{t('settings.exportHeading')}</h2>
      <p class="mv-muted">{t('settings.exportDesc')}</p>
      <div class="mv-button-row">
        <button type="button" class="mv-btn mv-touch-target" onclick={() => handleExport('csv')}>
          {t('settings.exportCsv')}
        </button>
        <button type="button" class="mv-btn mv-touch-target" onclick={() => handleExport('json')}>
          {t('settings.exportJson')}
        </button>
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => handleExport('report')}
        >
          {t('settings.exportReport')}
        </button>
      </div>
      {#if exportPreview}
        <details>
          <summary class="mv-muted">{exportPreview.filename}</summary>
          <pre class="mv-export-preview">{exportPreview.content.slice(0, 1200)}</pre>
        </details>
      {/if}
    </section>
  {/if}

  <section class="mv-card" aria-labelledby="sync-card-heading">
    <div class="mv-section-header">
      <h2 id="sync-card-heading">{t('settings.syncHeading')}</h2>
      <span class="mv-muted">
        {t('settings.pendingQueue')} <strong>{appStore.syncStatus.pendingCount}</strong>
      </span>
    </div>

    {#if appStore.syncStatus.isSignedIn}
      <div class="mv-sync-meta">
        <p><strong>{t('settings.account')}</strong> {appStore.syncStatus.cloudEmail}</p>
        <p><strong>{t('settings.server')}</strong> <code>{appStore.syncStatus.cloudApiUrl}</code></p>
        <p>
          <strong>{t('settings.lastSynced')}</strong>
          {appStore.syncStatus.lastSyncedAt
            ? new Date(appStore.syncStatus.lastSyncedAt).toLocaleString(i18n.locale)
            : t('settings.pendingInitial')}
        </p>
      </div>

      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          disabled={appStore.isSyncing || busy}
          onclick={handleSyncNow}
        >
          {appStore.isSyncing ? t('app.sync.syncing') : t('settings.syncNow')}
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          disabled={busy}
          onclick={handleLogout}
        >
          {t('settings.signOut')}
        </button>
      </div>
    {:else}
      <div class="mv-controls" role="group" aria-label={t('settings.syncHeading')}>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={mode === 'login'}
          onclick={() => (mode = 'login')}
        >
          {t('settings.signInTab')}
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={mode === 'register'}
          onclick={() => (mode = 'register')}
        >
          {t('settings.registerTab')}
        </button>
      </div>

      <form class="mv-form" onsubmit={submitAuth}>
        <div class="mv-form-row">
          <label class="mv-field">
            <span>{t('settings.email')}</span>
            <input type="email" required bind:value={email} placeholder="you@example.com" />
          </label>
          <label class="mv-field">
            <span>{t('settings.password')}</span>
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
            <span>{t('settings.deviceName')}</span>
            <input type="text" required bind:value={deviceName} placeholder="MacBook / iPhone" />
          </label>
          <label class="mv-field">
            <span>{t('settings.endpoint')}</span>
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
              ? t('settings.connecting')
              : mode === 'register'
                ? t('settings.createAccountBtn')
                : t('settings.signInBtn')}
          </button>
        </div>
      </form>
    {/if}
  </section>

  <section class="mv-card" aria-labelledby="audit-heading">
    <div class="mv-section-header">
      <h2 id="audit-heading">{t('settings.auditHeading')}</h2>
      <ds-badge type="info">{t('settings.auditEvents', { count: audits.length })}</ds-badge>
    </div>
    {#if audits.length === 0}
      <p class="mv-muted">{t('settings.auditEmpty')}</p>
    {:else}
      <ul class="mv-history-list">
        {#each audits as entry (entry.id)}
          <li class="mv-history-item">
            <div>
              <strong class="mv-capitalize">{entry.eventType.replaceAll('_', ' ')}</strong>
              <div class="mv-muted">{entry.details}</div>
              <div class="mv-muted">{new Date(entry.timestamp).toLocaleString(i18n.locale)}</div>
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
    <h2 id="delete-heading">{t('settings.deleteHeading')}</h2>
    <p class="mv-muted">{t('settings.deleteDesc')}</p>
    {#if !confirmDeleteStep}
      <div>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => (confirmDeleteStep = true)}
        >
          {t('settings.requestDelete')}
        </button>
      </div>
    {:else}
      <div class="mv-form">
        <label class="mv-field">
          <span>{t('settings.typeDelete')}</span>
          <input type="text" bind:value={deleteConfirmInput} placeholder="DELETE" />
        </label>
        <div class="mv-button-row">
          <button
            type="button"
            class="mv-btn mv-btn--primary mv-touch-target"
            disabled={busy || deleteConfirmInput.trim().toUpperCase() !== 'DELETE'}
            onclick={handleDeleteAll}
          >
            {busy ? t('settings.erasing') : t('settings.deleteConfirm')}
          </button>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            onclick={() => {
              confirmDeleteStep = false;
              deleteConfirmInput = '';
            }}
          >
            {t('app.cancel')}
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
