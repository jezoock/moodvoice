<script lang="ts">
  import { onMount } from 'svelte';
  import { t } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    acknowledgeDisclaimers,
    getCrisisHotlines,
    openExternalUri,
    type CrisisHotline,
  } from '../../lib/tauri/client';

  let acknowledged = $state(false);
  let saving = $state(false);
  let hotlines = $state<CrisisHotline[]>([]);

  onMount(async () => {
    hotlines = (await getCrisisHotlines('FR')).slice(0, 3);
  });

  async function continueFlow() {
    if (!acknowledged) return;
    saving = true;
    try {
      const next = await acknowledgeDisclaimers();
      appStore.applyBootState(next, '/onboarding/first-check-in');
    } finally {
      saving = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="disclaimer-heading">
  <header class="mv-flow-header">
    <ds-badge type="warning">{t('disclaimers.badge')}</ds-badge>
    <h1 id="disclaimer-heading">{t('disclaimers.title')}</h1>
    <p class="mv-muted">{t('disclaimers.desc')}</p>
  </header>

  <div class="mv-card">
    <h2>{t('disclaimers.supportTitle')}</h2>
    <p class="mv-muted">{t('disclaimers.supportDesc')}</p>
    <div class="mv-hotline-list">
      {#each hotlines as line}
        <button
          type="button"
          class="mv-hotline-btn mv-touch-target"
          onclick={() => openExternalUri(line.actionUri)}
        >
          <strong>{line.name} ({line.number})</strong>
          <span class="mv-muted">{line.description}</span>
        </button>
      {/each}
    </div>
  </div>

  <label class="mv-checkbox-row">
    <input type="checkbox" bind:checked={acknowledged} />
    <span>{t('disclaimers.checkbox')}</span>
  </label>

  <footer class="mv-flow-actions">
    <button
      type="button"
      class="mv-btn mv-touch-target"
      onclick={() => appStore.navigate('/crisis')}
    >
      {t('disclaimers.viewResources')}
    </button>
    <button
      type="button"
      class="mv-btn mv-btn--primary mv-touch-target"
      disabled={!acknowledged || saving}
      onclick={continueFlow}
    >
      {saving ? t('disclaimers.saving') : t('disclaimers.startFirst')}
    </button>
  </footer>
</section>
