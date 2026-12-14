<script lang="ts">
  import { onMount } from 'svelte';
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
    <ds-badge type="warning">Step 5 · Wellness Positioning</ds-badge>
    <h1 id="disclaimer-heading">What MoodVoice is — and isn't</h1>
    <p class="mv-muted">
      MoodVoice is an emotional wellness companion designed to help you reflect on your patterns. It
      is <strong>not a medical device</strong>, does not diagnose mental health conditions, and is
      not a substitute for licensed clinical care or emergency services.
    </p>
  </header>

  <div class="mv-card">
    <h2>24/7 Support is always 1 tap away</h2>
    <p class="mv-muted">You can reach free, confidential crisis lines anytime — even offline.</p>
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
    <span>
      I understand that MoodVoice is a general wellness companion and not a medical or emergency
      service.
    </span>
  </label>

  <footer class="mv-flow-actions">
    <button
      type="button"
      class="mv-btn mv-touch-target"
      onclick={() => appStore.navigate('/crisis')}
    >
      View All Crisis Resources
    </button>
    <button
      type="button"
      class="mv-btn mv-btn--primary mv-touch-target"
      disabled={!acknowledged || saving}
      onclick={continueFlow}
    >
      {saving ? 'Saving…' : 'Start First Check-In'}
    </button>
  </footer>
</section>
