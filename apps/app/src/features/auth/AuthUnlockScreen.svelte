<script lang="ts">
  import { i18n, t } from '../../lib/i18n/index.svelte';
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
        error = t('auth.unlock.lockedUntil', {
          time: new Date(result.lockedUntil).toLocaleTimeString(),
        });
      } else {
        error = t('auth.unlock.incorrect', { count: result.remainingAttempts });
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
    <h1 id="auth-unlock-heading">{t('auth.unlock.title')}</h1>
    <p class="mv-muted">{t('auth.unlock.desc')}</p>
  </header>

  <mv-pin-pad
    length={6}
    locale={i18n.locale}
    label={t('auth.unlock.padLabel')}
    {error}
    disabled={busy}
    {resetToken}
    onpinComplete={handlePinComplete}
  ></mv-pin-pad>
</section>
