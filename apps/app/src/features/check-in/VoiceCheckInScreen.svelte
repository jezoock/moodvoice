<script lang="ts">
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    ALL_EMOTIONS,
    confirmCheckIn,
    performCheckIn,
    type CheckInSubmissionResult,
    type Emotion,
  } from '../../lib/tauri/client';

  interface Props {
    isFirstCheckIn?: boolean;
  }

  let { isFirstCheckIn = false }: Props = $props();

  let phase = $state<'idle' | 'recording' | 'processing' | 'results'>('idle');
  let levels = $state<number[]>([]);
  let elapsedMs = $state(0);
  let submission = $state<CheckInSubmissionResult | null>(null);
  let selectedEmotion = $state<Emotion>('calm');
  let notes = $state('');
  let confirmed = $state(false);
  let error = $state('');
  let timerId: ReturnType<typeof setInterval> | null = null;

  function stopTimers() {
    if (timerId !== null) {
      clearInterval(timerId);
      timerId = null;
    }
  }

  async function handleOrbToggle() {
    error = '';
    if (phase === 'idle') {
      phase = 'recording';
      elapsedMs = 0;
      levels = [];
      timerId = setInterval(() => {
        elapsedMs += 150;
        const nextLevel = 0.2 + Math.abs(Math.sin(elapsedMs / 320)) * 0.65;
        levels = [...levels.slice(-23), nextLevel];
      }, 150);
      return;
    }

    if (phase === 'recording') {
      stopTimers();
      phase = 'processing';
      try {
        const result = await performCheckIn(Math.max(1000, elapsedMs));
        submission = result;
        selectedEmotion = result.record.emotionDetected;
        confirmed = false;
        notes = '';
        await appStore.refresh();
        phase = 'results';
      } catch (err) {
        error = err instanceof Error ? err.message : String(err);
        phase = 'idle';
      }
    }
  }

  async function handleConfirm() {
    if (!submission) return;
    try {
      await confirmCheckIn(submission.record.id, selectedEmotion, notes.trim() || null);
      confirmed = true;
      await appStore.refresh();
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
    }
  }

  function finish() {
    stopTimers();
    appStore.navigate('/');
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="checkin-heading">
  <header class="mv-flow-header">
    <ds-badge type="info">
      {isFirstCheckIn ? 'Step 6 · Guided First Check-In' : 'Voice Check-In'}
    </ds-badge>
    <h1 id="checkin-heading">
      {phase === 'results' ? "Here's what I heard" : 'Talk naturally about how you feel'}
    </h1>
    {#if phase !== 'results'}
      <p class="mv-muted">
        No structured prompts, no visible countdown pressure. Tap once to start speaking and tap
        again when you're done.
      </p>
    {/if}
  </header>

  {#if error}
    <ds-alert type="error" live>{error}</ds-alert>
  {/if}

  {#if phase !== 'results'}
    <div class="mv-capture-stage">
      <mv-voice-waveform
        {levels}
        active={phase === 'recording'}
        processing={phase === 'processing'}
      ></mv-voice-waveform>

      <mv-voice-orb
        state={phase}
        amplitude={levels.at(-1) ?? 0}
        size={92}
        onorbToggle={handleOrbToggle}
      ></mv-voice-orb>
    </div>
  {:else if submission}
    <div class="mv-results-stage">
      <mv-readiness-ring
        score={submission.record.readinessScore}
        baseline={submission.baseline.baselineAverage}
        size={210}
      ></mv-readiness-ring>

      <mv-coach-card
        emotion={selectedEmotion}
        tone={submission.record.toneLevel}
        message={submission.record.coachResponse}
        processing-type={submission.record.processingType}
        secondary={submission.record.secondaryEmotions.join(', ')}
      ></mv-coach-card>

      <div class="mv-card mv-confirm-box">
        <h2>Does that feel accurate?</h2>
        <div class="mv-chip-grid" role="radiogroup" aria-label="Confirm or adjust detected emotion">
          {#each ALL_EMOTIONS as emo}
            <button
              type="button"
              role="radio"
              aria-checked={selectedEmotion === emo}
              class="mv-chip mv-touch-target"
              class:mv-chip--selected={selectedEmotion === emo}
              onclick={() => {
                selectedEmotion = emo;
                confirmed = false;
              }}
            >
              {emo}
            </button>
          {/each}
        </div>

        <label class="mv-field">
          <span>Optional short note (max 200 chars)</span>
          <input
            type="text"
            maxlength={200}
            placeholder="e.g., Big presentation this afternoon"
            bind:value={notes}
          />
        </label>

        <div class="mv-flow-actions">
          <button type="button" class="mv-btn mv-touch-target" onclick={handleConfirm}>
            {confirmed ? 'Saved ✓' : 'Confirm Read'}
          </button>
          <button type="button" class="mv-btn mv-btn--primary mv-touch-target" onclick={finish}>
            Go to Dashboard
          </button>
        </div>
      </div>
    </div>
  {/if}

  {#if !isFirstCheckIn && phase !== 'results'}
    <footer class="mv-flow-actions">
      <button type="button" class="mv-btn mv-touch-target" onclick={finish}>Back to Home</button>
      <span></span>
    </footer>
  {/if}
</section>
