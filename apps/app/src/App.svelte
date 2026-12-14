<script lang="ts">
  import { onMount } from 'svelte';
  import {
    bootstrapAppState,
    isTauriRuntime,
    runPocPipeline,
    type PocStatusReport,
    type ToneLevel,
  } from './lib/tauri/client';

  let theme = $state<'dark' | 'light'>('dark');
  let tone = $state<ToneLevel>('standard');
  let running = $state(false);
  let pocReport = $state<PocStatusReport | null>(null);
  let errorMessage = $state<string | null>(null);
  let score = $state<number | null>(7);
  let baseline = $state<number | null>(6.4);
  let emotion = $state<string>('calm');
  let coachMessage = $state<string>(
    "I'm hearing calm, steady energy today. That's a good foundation to build on.",
  );

  const sampleLevels = [
    0.18, 0.32, 0.54, 0.72, 0.48, 0.63, 0.85, 0.58, 0.4, 0.67, 0.79, 0.44, 0.35, 0.61, 0.52, 0.28,
  ];

  $effect(() => {
    document.documentElement.dataset.theme = theme;
    document.documentElement.dataset.tone = tone;
  });

  onMount(async () => {
    try {
      const boot = await bootstrapAppState();
      tone = boot.activeTone;
      if (boot.latestCheckIn) {
        score = boot.latestCheckIn.readinessScore;
        emotion = boot.latestCheckIn.emotionDetected;
        coachMessage = boot.latestCheckIn.coachResponse;
      }
      if (boot.baseline?.baselineAverage != null) {
        baseline = boot.baseline.baselineAverage;
      }
    } catch (err) {
      errorMessage = err instanceof Error ? err.message : String(err);
    }
  });

  async function executePoc() {
    running = true;
    errorMessage = null;
    try {
      const report = await runPocPipeline();
      pocReport = report;
      score = report.readinessScore;
      emotion = report.detectedEmotion;
      tone = report.toneLevel;
      coachMessage = report.coachResponse;
    } catch (err) {
      errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      running = false;
    }
  }
</script>

<div class="mv-shell">
  <header class="mv-header">
    <div class="mv-brand">
      <h1 class="mv-brand__title">MoodVoice</h1>
      <ds-badge type="info">{isTauriRuntime() ? 'Tauri 2 Native' : 'Web Preview'}</ds-badge>
    </div>

    <div class="mv-controls" role="group" aria-label="Theme and tone controls">
      <button
        type="button"
        class="mv-btn mv-touch-target"
        onclick={() => (theme = theme === 'dark' ? 'light' : 'dark')}
      >
        Theme: {theme}
      </button>

      {#each ['standard', 'neutral', 'clinical'] as level}
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={tone === level}
          onclick={() => (tone = level as ToneLevel)}
        >
          {level}
        </button>
      {/each}
    </div>
  </header>

  <main class="mv-main">
    {#if errorMessage}
      <ds-alert type="error" live>{errorMessage}</ds-alert>
    {/if}

    <section class="mv-surface mv-hero" aria-label="Daily Readiness Score">
      <mv-readiness-ring {score} {baseline} label="Readiness Score" size={220}></mv-readiness-ring>

      <div class="mv-voice-panel">
        <mv-voice-waveform levels={sampleLevels} active={running} processing={running}
        ></mv-voice-waveform>

        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          disabled={running}
          onclick={executePoc}
        >
          {running ? 'Running Edge Pipeline…' : 'Run Phase 0 Rust Edge POC'}
        </button>
      </div>
    </section>

    <section class="mv-grid-section" aria-label="Quiet Coach Feedback">
      <mv-coach-card {emotion} {tone} message={coachMessage} processing-type="edge"></mv-coach-card>

      {#if pocReport}
        <article class="mv-card mv-poc-report" aria-live="polite">
          <h2>Rust Core POC Verification</h2>
          <dl class="mv-metrics">
            <div>
              <dt>SQLCipher AES-256</dt>
              <dd>{pocReport.sqlcipherVerified ? 'Verified (wrong key rejected)' : 'Preview'}</dd>
            </div>
            <div>
              <dt>MFCC DSP (rustfft)</dt>
              <dd>{pocReport.mfccFrames} frames × {pocReport.mfccCoefficients} coeffs</dd>
            </div>
            <div>
              <dt>ML Runtime</dt>
              <dd>{pocReport.mlEngine} ({pocReport.mlInferenceMs} ms)</dd>
            </div>
          </dl>
        </article>
      {/if}
    </section>
  </main>
</div>

<style>
  .mv-shell {
    max-width: 960px;
    margin: 0 auto;
    padding: calc(1.25rem + var(--mv-safe-top, 0px)) 1.25rem calc(2rem + var(--mv-safe-bottom, 0px));
    display: flex;
    flex-direction: column;
    gap: 1.5rem;
  }

  .mv-header {
    display: flex;
    flex-wrap: wrap;
    justify-content: space-between;
    align-items: center;
    gap: 1rem;
  }

  .mv-brand {
    display: flex;
    align-items: center;
    gap: 0.75rem;
  }

  .mv-brand__title {
    margin: 0;
    font-size: 1.5rem;
    font-weight: 600;
  }

  .mv-controls {
    display: flex;
    flex-wrap: wrap;
    gap: 0.5rem;
  }

  .mv-main {
    display: flex;
    flex-direction: column;
    gap: 1.5rem;
  }

  .mv-hero {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
    align-items: center;
    gap: 1.5rem;
    padding: 1.75rem;
  }

  .mv-voice-panel {
    display: flex;
    flex-direction: column;
    align-items: stretch;
    gap: 1rem;
  }

  .mv-grid-section {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
    gap: 1.25rem;
  }

  .mv-btn {
    border: 1px solid var(--mv-border-subtle);
    background: var(--mv-bg-card);
    color: var(--mv-text-primary);
    border-radius: 10px;
    padding: 0.55rem 1rem;
    cursor: pointer;
    font-weight: 500;
    text-transform: capitalize;
    box-shadow: var(--mv-shadow-soft);
    transition: background-color var(--mv-motion-duration) ease;
  }

  .mv-btn--active,
  .mv-btn--primary {
    background: var(--ds-color-primary-base);
    border-color: var(--ds-color-primary-base);
    color: #ffffff;
  }

  .mv-poc-report h2 {
    font-size: 1.05rem;
    margin: 0 0 0.75rem;
  }

  .mv-metrics {
    display: grid;
    gap: 0.6rem;
    margin: 0;
  }

  .mv-metrics dt {
    font-size: 0.75rem;
    text-transform: uppercase;
    letter-spacing: 0.04em;
    color: var(--mv-text-secondary);
  }

  .mv-metrics dd {
    margin: 0.1rem 0 0;
    font-size: 0.95rem;
    font-weight: 500;
  }
</style>
