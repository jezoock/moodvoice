<script lang="ts">
  import { t } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import { saveResearchConsent } from '../../lib/tauri/client';

  let saving = $state(false);
  let error = $state('');

  async function choose(optedIn: boolean) {
    saving = true;
    error = '';
    try {
      const next = await saveResearchConsent(optedIn);
      appStore.applyBootState(next, '/trusted-circle/setup');
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
    } finally {
      saving = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="research-heading">
  <header class="mv-flow-header">
    <ds-badge type="info">{t('research.badge')}</ds-badge>
    <h1 id="research-heading">{t('research.title')}</h1>
    <p class="mv-muted">{t('research.desc')}</p>
  </header>

  <ul class="mv-bullet-list">
    <li>{t('research.p1')}</li>
    <li>{t('research.p2')}</li>
    <li>{t('research.p3')}</li>
  </ul>

  {#if error}
    <ds-alert type="error" live>{error}</ds-alert>
  {/if}

  <footer class="mv-flow-actions">
    <button
      type="button"
      class="mv-btn mv-touch-target"
      disabled={saving}
      onclick={() => choose(false)}
    >
      {t('research.decline')}
    </button>
    <button
      type="button"
      class="mv-btn mv-btn--primary mv-touch-target"
      disabled={saving}
      onclick={() => choose(true)}
    >
      {t('research.accept')}
    </button>
  </footer>
</section>
