<script lang="ts">
  import { appStore } from '../../lib/stores/app.svelte';
  import { setupPinAuth } from '../../lib/tauri/client';

  let step = $state<'create' | 'confirm'>('create');
  let firstPin = $state('');
  let error = $state('');
  let busy = $state(false);
  let resetToken = $state(0);

  async function handlePinComplete(event: CustomEvent<string>) {
    const pin = event.detail;
    error = '';

    if (step === 'create') {
      firstPin = pin;
      step = 'confirm';
      resetToken += 1;
      return;
    }

    if (pin !== firstPin) {
      error = 'PINs do not match. Please try again.';
      step = 'create';
      firstPin = '';
      resetToken += 1;
      return;
    }

    busy = true;
    try {
      const next = await setupPinAuth(pin);
      appStore.applyBootState(next, '/onboarding');
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
      step = 'create';
      firstPin = '';
      resetToken += 1;
    } finally {
      busy = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="auth-setup-heading">
  <header class="mv-flow-header">
    <ds-badge type="info">Step 1 · Privacy Lock</ds-badge>
    <h1 id="auth-setup-heading">Protect your emotional data</h1>
    <p class="mv-muted">
      Set a 6-digit PIN stored locally with Argon2id hashing. On mobile devices you can also enable
      Face ID or fingerprint unlock later.
    </p>
  </header>

  <mv-pin-pad
    length={6}
    label={step === 'create' ? 'Create a 6-digit PIN' : 'Confirm your 6-digit PIN'}
    {error}
    disabled={busy}
    {resetToken}
    onpinComplete={handlePinComplete}
  ></mv-pin-pad>
</section>
