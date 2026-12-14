<script lang="ts">
  import { appStore } from '../../lib/stores/app.svelte';
  import { completeOnboarding } from '../../lib/tauri/client';

  interface Slide {
    badge: string;
    title: string;
    body: string;
    points: string[];
  }

  const slides: Slide[] = [
    {
      badge: 'Quiet Coach',
      title: 'Speak naturally. Be understood.',
      body: 'No daily journaling, no mood grids, no streak guilt. Talk out loud for under 60 seconds and MoodVoice reads the emotional cadence in your voice.',
      points: [
        'Daily Emotional Readiness Score (1–10) calibrated to your personal baseline',
        'Adaptive tone: supportive, direct, or calm & serious when things are heavy',
        'Private by default across your phone and computer',
      ],
    },
    {
      badge: 'Voice Analysis',
      title: 'How voice analysis actually works',
      body: 'MoodVoice extracts acoustic patterns (cadence, pitch energy, spectral texture) — focusing on how you sound, not grading what you say.',
      points: [
        'Foreground-only capture: MoodVoice never listens in the background',
        'Audio buffers are discarded immediately after analysis (< 60s)',
        'You can confirm or correct every emotional read anytime',
      ],
    },
    {
      badge: 'Your Choice',
      title: 'On-device or Cloud — you decide',
      body: 'In the next step you will choose where your voice is processed and grant explicit biometric consent before any recording ever starts.',
      points: [
        'On-device (Edge): 100% local Rust inference, voice never leaves your device',
        'Cloud: higher-nuance analysis in RAM only, deleted immediately after response',
        'Change your preference or export/delete all data at any time',
      ],
    },
  ];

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
  <div class="mv-step-dots" role="status" aria-label={`Step ${index + 1} of ${slides.length}`}>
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
        Back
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
        Continue
      </button>
    {:else}
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        disabled={saving}
        onclick={finish}
      >
        {saving ? 'Continuing…' : 'Review Biometric Consent'}
      </button>
    {/if}
  </footer>
</section>
