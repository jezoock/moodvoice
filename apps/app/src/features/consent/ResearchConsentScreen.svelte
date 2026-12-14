<script lang="ts">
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
    <ds-badge type="info">Step 3 · Optional Research Contribution</ds-badge>
    <h1 id="research-heading">Help improve emotional recognition?</h1>
    <p class="mv-muted">
      Completely optional. Choosing to opt out has zero impact on MoodVoice features or accuracy for
      your personal baseline.
    </p>
  </header>

  <ul class="mv-bullet-list">
    <li>Only anonymized aggregate acoustic metrics & corrected emotion labels — never raw audio or PII</li>
    <li>Used solely to improve voice accuracy across accents and speech diversity</li>
    <li>Withdraw anytime from Data & Privacy settings</li>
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
      No Thanks, Keep Private
    </button>
    <button
      type="button"
      class="mv-btn mv-btn--primary mv-touch-target"
      disabled={saving}
      onclick={() => choose(true)}
    >
      Opt In (Anonymized)
    </button>
  </footer>
</section>
