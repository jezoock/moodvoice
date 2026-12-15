<script lang="ts">
  import { t } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import { completeOnboarding } from '../../lib/tauri/client';

  interface Slide {
    badge: string;
    title: string;
    body: string;
    points: string[];
  }

  const slides = $derived<Slide[]>([
    {
      badge: t('onboarding.slide1.badge'),
      title: t('onboarding.slide1.title'),
      body: t('onboarding.slide1.body'),
      points: [t('onboarding.slide1.p1'), t('onboarding.slide1.p2'), t('onboarding.slide1.p3')],
    },
    {
      badge: t('onboarding.slide2.badge'),
      title: t('onboarding.slide2.title'),
      body: t('onboarding.slide2.body'),
      points: [t('onboarding.slide2.p1'), t('onboarding.slide2.p2'), t('onboarding.slide2.p3')],
    },
    {
      badge: t('onboarding.slide3.badge'),
      title: t('onboarding.slide3.title'),
      body: t('onboarding.slide3.body'),
      points: [t('onboarding.slide3.p1'), t('onboarding.slide3.p2'), t('onboarding.slide3.p3')],
    },
  ]);

  let index = $state(0);
  let saving = $state(false);

  async function finish() {
    saving = true;
    try {
      const next = await completeOnboarding();
      appStore.applyBootState(next, '/consent');
    } finally {
      saving = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="onboarding-heading">
  <div
    class="mv-step-dots"
    role="status"
    aria-label={t('onboarding.stepAria', { step: index + 1, total: slides.length })}
  >
    {#each slides as _, i}
      <span class="mv-step-dot" class:mv-step-dot--active={i === index}></span>
    {/each}
  </div>

  <header class="mv-flow-header">
    <ds-badge type="info">{slides[index].badge}</ds-badge>
    <h1 id="onboarding-heading">{slides[index].title}</h1>
    <p class="mv-muted">{slides[index].body}</p>
  </header>

  <ul class="mv-bullet-list">
    {#each slides[index].points as point}
      <li>{point}</li>
    {/each}
  </ul>

  <footer class="mv-flow-actions">
    {#if index > 0}
      <button type="button" class="mv-btn mv-touch-target" onclick={() => (index -= 1)}>
        {t('app.back')}
      </button>
    {:else}
      <span></span>
    {/if}

    {#if index < slides.length - 1}
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        onclick={() => (index += 1)}
      >
        {t('app.continue')}
      </button>
    {:else}
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        disabled={saving}
        onclick={finish}
      >
        {saving ? t('onboarding.continuing') : t('onboarding.reviewConsent')}
      </button>
    {/if}
  </footer>
</section>
