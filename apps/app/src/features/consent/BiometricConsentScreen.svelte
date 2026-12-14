<script lang="ts">
  import { appStore } from '../../lib/stores/app.svelte';
  import { saveBiometricConsent, type ProcessingPreference } from '../../lib/tauri/client';

  let preference = $state<ProcessingPreference>('edge');
  let consented = $state(false);
  let saving = $state(false);
  let error = $state('');

  async function submitConsent() {
    if (!consented) {
      error = 'Please confirm your explicit biometric voice consent to continue.';
      return;
    }
    saving = true;
    error = '';
    try {
      await saveBiometricConsent(preference);
      await appStore.refresh();
      appStore.navigate('/consent/research');
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
    } finally {
      saving = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="bipa-heading">
  <header class="mv-flow-header">
    <ds-badge type="info">Step 2 · Biometric Consent (BIPA / GDPR)</ds-badge>
    <h1 id="bipa-heading">Choose how your voice is processed</h1>
    <p class="mv-muted">
      Voice acoustic signatures are sensitive biometric data. MoodVoice never records without your
      explicit consent and never stores raw voice recordings permanently.
    </p>
  </header>

  <div class="mv-option-grid" role="radiogroup" aria-label="Voice processing preference">
    <button
      type="button"
      role="radio"
      aria-checked={preference === 'edge'}
      class="mv-option-card mv-touch-target"
      class:mv-option-card--selected={preference === 'edge'}
      onclick={() => (preference = 'edge')}
    >
      <strong>On-Device (Edge) — Recommended</strong>
      <span>All MFCC extraction and emotion inference runs locally in Rust. Audio never leaves your device.</span>
    </button>

    <button
      type="button"
      role="radio"
      aria-checked={preference === 'cloud'}
      class="mv-option-card mv-touch-target"
      class:mv-option-card--selected={preference === 'cloud'}
      onclick={() => (preference = 'cloud')}
    >
      <strong>Cloud Analysis (TLS 1.3, RAM-only)</strong>
      <span>Encrypted transmission to MoodVoice API for deeper nuance; audio buffer is discarded immediately after analysis.</span>
    </button>
  </div>

  <label class="mv-checkbox-row">
    <input type="checkbox" bind:checked={consented} />
    <span>
      I explicitly consent to MoodVoice analyzing vocal acoustic characteristics from my voice
      check-ins using the <strong>{preference === 'edge' ? 'On-Device' : 'Cloud'}</strong> mode
      selected above. I can withdraw consent or delete all data at any time.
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
      {saving ? 'Recording Consent…' : 'Grant Consent & Continue'}
    </button>
  </footer>
</section>
