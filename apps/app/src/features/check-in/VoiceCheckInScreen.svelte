<script lang="ts">
  import { onDestroy } from 'svelte';
  import { WebAudioMicRecorder } from '../../lib/audio/webRecorder';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    ALL_EMOTIONS,
    analyzePcmCheckIn,
    cancelNativeRecording,
    confirmCheckIn,
    discardPendingAudio,
    performCheckIn,
    pollRecordingStatus,
    retryPendingCheckIn,
    startNativeRecording,
    stopAndAnalyzeNativeRecording,
    type CheckInSubmissionResult,
    type Emotion,
  } from '../../lib/tauri/client';

  interface Props {
    isFirstCheckIn?: boolean;
  }

  let { isFirstCheckIn = false }: Props = $props();

  type CaptureMode = 'native' | 'web' | 'guided';
  type Phase = 'idle' | 'recording' | 'processing' | 'network_error' | 'results';

  let phase = $state<Phase>('idle');
  let captureMode = $state<CaptureMode>('guided');
  let levels = $state<number[]>([]);
  let elapsedMs = $state(0);
  let silenceDetected = $state(false);
  let submission = $state<CheckInSubmissionResult | null>(null);
  let selectedEmotion = $state<Emotion>('calm');
  let notes = $state('');
  let confirmed = $state(false);
  let error = $state('');
  let pollTimer: ReturnType<typeof setInterval> | null = null;
  const webMic = new WebAudioMicRecorder();

  function stopPolling() {
    if (pollTimer !== null) {
      clearInterval(pollTimer);
      pollTimer = null;
    }
  }

  onDestroy(() => {
    stopPolling();
    void webMic.cancel();
    void cancelNativeRecording();
  });

  function isCloudNetworkError(err: unknown): boolean {
    const raw = typeof err === 'string' ? err : err instanceof Error ? err.message : JSON.stringify(err);
    return (
      raw.includes('cloud_network_error') ||
      raw.includes('cloud_http_error') ||
      raw.includes('timed out')
    );
  }

  async function startCapture() {
    error = '';
    silenceDetected = false;
    elapsedMs = 0;
    levels = [];

    // 1. Prefer native Rust cpal capture on Desktop Tauri (zero disk files, zero WebView quirks)
    try {
      await startNativeRecording();
      captureMode = 'native';
      phase = 'recording';
      pollTimer = setInterval(async () => {
        try {
          const status = await pollRecordingStatus();
          elapsedMs = status.durationMs;
          silenceDetected = status.silenceDetected;
          levels = [...levels.slice(-23), Math.max(0.1, status.amplitude)];
        } catch {
          // Non-critical telemetry poll error
        }
      }, 120);
      return;
    } catch {
      // Fall through to Web Audio API microphone capture
    }

    // 2. Web Audio API microphone capture (mobile WebView / browser preview with mic)
    try {
      await webMic.start();
      captureMode = 'web';
      phase = 'recording';
      pollTimer = setInterval(() => {
        const status = webMic.getStatus();
        elapsedMs = status.durationMs;
        silenceDetected = status.silenceDetected;
        levels = [...levels.slice(-23), Math.max(0.1, status.amplitude)];
      }, 120);
      return;
    } catch {
      // 3. Guided demo fallback when no microphone hardware or permission is present
      captureMode = 'guided';
      phase = 'recording';
      pollTimer = setInterval(() => {
        elapsedMs += 140;
        const nextLevel = 0.2 + Math.abs(Math.sin(elapsedMs / 320)) * 0.65;
        levels = [...levels.slice(-23), nextLevel];
      }, 140);
    }
  }

  async function finishCapture() {
    stopPolling();
    phase = 'processing';
    error = '';
    try {
      let result: CheckInSubmissionResult;
      if (captureMode === 'native') {
        result = await stopAndAnalyzeNativeRecording();
      } else if (captureMode === 'web') {
        const captured = await webMic.stop();
        result = await analyzePcmCheckIn(
          captured.samples,
          captured.sampleRate,
          captured.durationMs,
        );
      } else {
        result = await performCheckIn(Math.max(1000, elapsedMs));
      }
      await applyResult(result);
    } catch (err) {
      if (isCloudNetworkError(err)) {
        phase = 'network_error';
        return;
      }
      error = err instanceof Error ? err.message : String(err);
      phase = 'idle';
    }
  }

  async function retryCloud() {
    phase = 'processing';
    error = '';
    try {
      const result = await retryPendingCheckIn(false);
      await applyResult(result);
    } catch (err) {
      if (isCloudNetworkError(err)) {
        phase = 'network_error';
        return;
      }
      error = err instanceof Error ? err.message : String(err);
      phase = 'idle';
    }
  }

  async function fallbackToEdge() {
    phase = 'processing';
    error = '';
    try {
      const result = await retryPendingCheckIn(true);
      await applyResult(result);
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
      phase = 'idle';
    }
  }

  async function cancelCapture() {
    stopPolling();
    if (captureMode === 'native') {
      await cancelNativeRecording();
    } else if (captureMode === 'web') {
      await webMic.cancel();
    }
    await discardPendingAudio();
    silenceDetected = false;
    levels = [];
    elapsedMs = 0;
    phase = 'idle';
  }

  async function applyResult(result: CheckInSubmissionResult) {
    submission = result;
    selectedEmotion = result.record.emotionDetected;
    confirmed = false;
    notes = '';
    await appStore.refresh();
    phase = 'results';
  }

  async function handleOrbToggle() {
    if (phase === 'idle') {
      await startCapture();
    } else if (phase === 'recording') {
      await finishCapture();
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
    void cancelCapture();
    appStore.navigate('/');
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="checkin-heading">
  <header class="mv-flow-header">
    <div class="mv-button-row">
      <ds-badge type="info">
        {isFirstCheckIn ? 'Step 6 · Guided First Check-In' : 'Voice Check-In'}
      </ds-badge>
      <ds-badge type="info">
        {appStore.boot?.processingPreference === 'cloud' ? 'Cloud Mode' : 'On-Device Mode'}
      </ds-badge>
    </div>

    <h1 id="checkin-heading">
      {#if phase === 'results'}
        Here's what I heard
      {:else if phase === 'network_error'}
        Cloud server unreachable
      {:else}
        Talk naturally about how you feel
      {/if}
    </h1>

    {#if phase === 'idle' || phase === 'recording'}
      <p class="mv-muted">
        No structured prompts, no countdown pressure. Tap once to speak naturally and tap again when
        you're finished.
      </p>
    {/if}
  </header>

  {#if error}
    <ds-alert type="error" live>{error}</ds-alert>
  {/if}

  {#if phase === 'network_error'}
    <div class="mv-card mv-confirm-box">
      <p class="mv-muted">
        Couldn't reach the MoodVoice cloud analyzer. Your voice buffer is still safely held in RAM
        (&lt; 60s) — you can retry or analyze privately on-device without re-recording.
      </p>
      <div class="mv-flow-actions">
        <button type="button" class="mv-btn mv-touch-target" onclick={retryCloud}>
          Retry Cloud
        </button>
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={fallbackToEdge}
        >
          Analyze On-Device Instead
        </button>
      </div>
    </div>
  {:else if phase !== 'results'}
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
        caption={phase === 'recording'
          ? captureMode === 'native'
            ? 'Listening via native mic… tap to finish'
            : captureMode === 'web'
              ? 'Listening via microphone… tap to finish'
              : 'Guided check-in active… tap to finish'
          : undefined}
        onorbToggle={handleOrbToggle}
      ></mv-voice-orb>

      {#if phase === 'recording' && silenceDetected}
        <ds-alert type="info" live>
          It's quiet on the mic — take your time, or tap Stop when you're ready.
        </ds-alert>
      {/if}

      {#if phase === 'recording'}
        <button type="button" class="mv-btn mv-touch-target" onclick={cancelCapture}>
          Cancel & Discard Audio
        </button>
      {/if}
    </div>
  {:else if submission}
    <div class="mv-results-stage">
      {#if submission.usedEdgeFallback}
        <ds-alert type="info">
          Analyzed privately on-device after cloud connection failed. Audio buffer wiped.
        </ds-alert>
      {/if}

      <mv-readiness-ring
        score={submission.record.readinessScore}
        baseline={submission.baseline.baselineAverage}
        size={210}
      ></mv-readiness-ring>

      <div class="mv-button-row">
        <ds-badge type="info">Intensity: {submission.record.intensity}</ds-badge>
        <ds-badge type="info">
          Confidence: {Math.round(submission.record.confidence * 100)}%
        </ds-badge>
      </div>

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
