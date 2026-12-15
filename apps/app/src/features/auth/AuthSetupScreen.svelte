<script lang="ts">
  import { i18n, t } from '../../lib/i18n/index.svelte';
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
      error = t('auth.setup.mismatch');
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
    <ds-badge type="info">{t('auth.setup.badge')}</ds-badge>
    <h1 id="auth-setup-heading">{t('auth.setup.title')}</h1>
    <p class="mv-muted">{t('auth.setup.desc')}</p>
  </header>

  <mv-pin-pad
    length={6}
    locale={i18n.locale}
    label={step === 'create' ? t('auth.setup.createLabel') : t('auth.setup.confirmLabel')}
    {error}
    disabled={busy}
    {resetToken}
    onpinComplete={handlePinComplete}
  ></mv-pin-pad>
</section>
