<script lang="ts">
  import { t } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import { saveBiometricConsent, type ProcessingPreference } from '../../lib/tauri/client';

  let preference = $state<ProcessingPreference>('edge');
  let consented = $state(false);
  let saving = $state(false);
  let error = $state('');
  let grantedSummary = $state<{ preference: ProcessingPreference; grantedAt: string } | null>(null);

  async function submitConsent() {
    if (!consented) {
      error = t('consent.errorRequired');
      return;
    }
    saving = true;
    error = '';
    try {
      const record = await saveBiometricConsent(preference);
      grantedSummary = {
        preference: record.processingPreference,
        grantedAt: record.grantedAt,
      };
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
    } finally {
      saving = false;
    }
  }

  async function proceedToResearch() {
    await appStore.refresh();
    appStore.navigate('/consent/research');
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="bipa-heading">
  <header class="mv-flow-header">
    <ds-badge type="info">{t('consent.badge')}</ds-badge>
    <h1 id="bipa-heading">
      {grantedSummary ? t('consent.titleRecorded') : t('consent.titleChoose')}
    </h1>
    <p class="mv-muted">
      {grantedSummary ? t('consent.descRecorded') : t('consent.descChoose')}
    </p>
  </header>

  {#if grantedSummary}
    <div class="mv-card">
      <p>
        <strong>{t('consent.modeLabel')}</strong>
        {grantedSummary.preference === 'edge'
          ? t('consent.modeEdgeDesc')
          : t('consent.modeCloudDesc')}
      </p>
      <p class="mv-muted">
        <strong>{t('consent.timestampLabel')}</strong> {new Date(grantedSummary.grantedAt).toISOString()}
      </p>
    </div>

    <footer class="mv-flow-actions">
      <button
        type="button"
        class="mv-btn mv-touch-target"
        onclick={() => (grantedSummary = null)}
      >
        {t('consent.changeChoice')}
      </button>
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        onclick={proceedToResearch}
      >
        {t('app.continue')}
      </button>
    </footer>
  {:else}
    <div class="mv-option-grid" role="radiogroup" aria-label={t('consent.radioAria')}>
      <button
        type="button"
        role="radio"
        aria-checked={preference === 'edge'}
        class="mv-option-card mv-touch-target"
        class:mv-option-card--selected={preference === 'edge'}
        onclick={() => (preference = 'edge')}
      >
        <strong>{t('consent.edgeTitle')}</strong>
        <span>{t('consent.edgeBody')}</span>
      </button>

      <button
        type="button"
        role="radio"
        aria-checked={preference === 'cloud'}
        class="mv-option-card mv-touch-target"
        class:mv-option-card--selected={preference === 'cloud'}
        onclick={() => (preference = 'cloud')}
      >
        <strong>{t('consent.cloudTitle')}</strong>
        <span>{t('consent.cloudBody')}</span>
      </button>
    </div>

    <label class="mv-checkbox-row">
      <input type="checkbox" bind:checked={consented} />
      <span>
        {t('consent.checkboxText', {
          mode: preference === 'edge' ? t('consent.modeEdgeShort') : t('consent.modeCloudShort'),
        })}
      </span>
    </label>

    {#if error}
      <ds-alert type="error" live>{error}</ds-alert>
    {/if}

    <footer class="mv-flow-actions">
      <span></span>
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        disabled={!consented || saving}
        onclick={submitConsent}
      >
        {saving ? t('consent.recording') : t('consent.submit')}
      </button>
    </footer>
  {/if}
</section>
