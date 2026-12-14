<script lang="ts">
  import { onMount } from 'svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    completePostCrisisFollowup,
    getCrisisAssessment,
    respondImOkay,
    runPocPipeline,
    type CrisisAssessment,
    type PocStatusReport,
  } from '../../lib/tauri/client';

  let pocReport = $state<PocStatusReport | null>(null);
  let pocBusy = $state(false);
  let assessment = $state<CrisisAssessment | null>(null);
  let safetyAckMessage = $state<string | null>(null);
  let imOkayDismissed = $state(false);

  async function loadAssessment() {
    try {
      assessment = await getCrisisAssessment();
    } catch {
      assessment = null;
    }
  }

  onMount(() => {
    loadAssessment();
  });

  async function verifyVault() {
    pocBusy = true;
    try {
      pocReport = await runPocPipeline();
      await appStore.refresh();
      await loadAssessment();
    } finally {
      pocBusy = false;
    }
  }

  async function handleImOkay(isOkay: boolean) {
    await respondImOkay(isOkay);
    imOkayDismissed = true;
    if (isOkay) {
      safetyAckMessage =
        "Glad you're okay right now. Immediate support remains one tap away whenever you need it.";
      await loadAssessment();
    } else {
      appStore.navigate('/crisis');
    }
  }

  async function handleFollowUpDone() {
    await completePostCrisisFollowup('Feeling steadier after checking in.');
    safetyAckMessage = 'Thank you for checking back in. Your recovery pace matters.';
    await loadAssessment();
  }
</script>

<div class="mv-dashboard">
  {#if safetyAckMessage}
    <ds-alert type="info" live>{safetyAckMessage}</ds-alert>
  {/if}

  {#if assessment?.triggersImOkayPrompt && !imOkayDismissed}
    <section class="mv-surface mv-card mv-safety-banner" aria-labelledby="im-okay-heading">
      <div class="mv-section-header">
        <h2 id="im-okay-heading">Gentle Check-In — Are You Okay?</h2>
        <ds-badge type="error">Safety Check</ds-badge>
      </div>
      <p class="mv-muted">
        I noticed signs of heavy emotional strain in your recent check-ins. There's no pressure —
        let me know what would feel most supportive right now.
      </p>
      {#if assessment.reasons.length > 0}
        <ul class="mv-bullet-list">
          {#each assessment.reasons as reason}
            <li>{reason}</li>
          {/each}
        </ul>
      {/if}
      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => handleImOkay(true)}
        >
          I'm Okay Right Now
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => handleImOkay(false)}
        >
          Open Support &amp; Trusted Circle
        </button>
      </div>
    </section>
  {/if}

  {#if assessment?.postCrisisFollowUpDue}
    <section class="mv-card" aria-labelledby="followup-heading">
      <div class="mv-section-header">
        <h2 id="followup-heading">Gentle Follow-Up</h2>
        <ds-badge type="info">Post-Crisis Care</ds-badge>
      </div>
      <p class="mv-muted">
        You went through a tough moment recently. How are things settling today?
      </p>
      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => appStore.navigate('/check-in')}
        >
          Record a Gentle Check-In
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={handleFollowUpDone}
        >
          I'm Feeling Steadier
        </button>
      </div>
    </section>
  {/if}

  <section class="mv-surface mv-hero" aria-label="Daily Readiness Score">
    <mv-readiness-ring
      score={appStore.boot?.latestCheckIn?.readinessScore ?? null}
      baseline={appStore.boot?.baseline?.baselineAverage ?? null}
      label="Readiness Score"
      size={220}
    ></mv-readiness-ring>

    <div class="mv-hero-actions">
      <h1>Quiet Coach</h1>
      <p class="mv-muted">
        {#if appStore.boot?.latestCheckIn}
          Last check-in:
          <strong class="mv-capitalize">
            {appStore.boot.latestCheckIn.confirmedEmotion ??
              appStore.boot.latestCheckIn.emotionDetected}
          </strong>
          ({appStore.boot.latestCheckIn.processingType})
        {:else}
          Speak for under 60 seconds whenever you're ready.
        {/if}
      </p>

      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => appStore.navigate('/check-in')}
        >
          Start Voice Check-In
        </button>

        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => appStore.navigate('/history')}
        >
          Patterns &amp; Breathing
        </button>

        <button
          type="button"
          class="mv-btn mv-touch-target"
          disabled={pocBusy}
          onclick={verifyVault}
        >
          {pocBusy ? 'Verifying…' : 'Verify Vault'}
        </button>
      </div>
    </div>
  </section>

  {#if appStore.boot?.latestCheckIn}
    <mv-coach-card
      emotion={appStore.boot.latestCheckIn.confirmedEmotion ??
        appStore.boot.latestCheckIn.emotionDetected}
      tone={appStore.activeTone}
      message={appStore.boot.latestCheckIn.coachResponse}
      processing-type={appStore.boot.latestCheckIn.processingType}
      secondary={appStore.boot.latestCheckIn.secondaryEmotions.join(', ')}
    ></mv-coach-card>
  {/if}

  {#if pocReport}
    <article class="mv-card" aria-live="polite">
      <h2>Vault &amp; Edge Diagnostics</h2>
      <p class="mv-muted">
        SQLCipher AES-256:
        <strong>{pocReport.sqlcipherVerified ? 'Verified' : 'Web Preview'}</strong>
        · MFCC: <strong>{pocReport.mfccFrames}×{pocReport.mfccCoefficients}</strong> · Engine:
        <strong>{pocReport.mlEngine}</strong> ({pocReport.mlInferenceMs} ms)
      </p>
    </article>
  {/if}

  <section class="mv-card" aria-labelledby="recent-heading">
    <div class="mv-section-header">
      <h2 id="recent-heading">Recent Check-Ins</h2>
      <div class="mv-controls">
        <ds-badge type="info">{appStore.recentCheckIns.length} stored</ds-badge>
        <button
          type="button"
          class="mv-btn"
          onclick={() => appStore.navigate('/history')}
        >
          Full Insights
        </button>
      </div>
    </div>

    {#if appStore.recentCheckIns.length === 0}
      <p class="mv-muted">No check-ins recorded yet.</p>
    {:else}
      <ul class="mv-history-list">
        {#each appStore.recentCheckIns as item (item.id)}
          <li class="mv-history-item">
            <div>
              <strong class="mv-capitalize">
                {item.confirmedEmotion ?? item.emotionDetected}
              </strong>
              <span class="mv-muted"> · {new Date(item.timestamp).toLocaleString()}</span>
              {#if item.userNotes}
                <div class="mv-muted">“{item.userNotes}”</div>
              {/if}
            </div>
            <span class="mv-score-pill">{item.readinessScore}/10</span>
          </li>
        {/each}
      </ul>
    {/if}
  </section>
</div>

<style>
  .mv-safety-banner {
    border: 2px solid var(--ds-color-error-base, #e57373);
  }
</style>
