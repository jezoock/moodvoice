<script lang="ts">
  import { appStore } from '../../lib/stores/app.svelte';
  import { verifyPinAuth } from '../../lib/tauri/client';

  let error = $state('');
  let busy = $state(false);
  let resetToken = $state(0);

  async function handlePinComplete(event: CustomEvent<string>) {
    busy = true;
    error = '';
    try {
      const result = await verifyPinAuth(event.detail);
      if (result.authenticated) {
        await appStore.refresh();
        return;
      }
      if (result.lockedUntil) {
        error = `Too many failed attempts. Locked until ${new Date(result.lockedUntil).toLocaleTimeString()}.`;
      } else {
        error = `Incorrect PIN. ${result.remainingAttempts} attempt${result.remainingAttempts === 1 ? '' : 's'} remaining.`;
      }
      resetToken += 1;
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
      resetToken += 1;
    } finally {
      busy = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="auth-unlock-heading">
  <header class="mv-flow-header">
    <h1 id="auth-unlock-heading">Welcome back</h1>
    <p class="mv-muted">Enter your PIN to unlock your encrypted MoodVoice vault.</p>
  </header>

  <mv-pin-pad
    length={6}
    label="Unlock MoodVoice"
    {error}
    disabled={busy}
    {resetToken}
    onpinComplete={handlePinComplete}
  ></mv-pin-pad>
</section>
