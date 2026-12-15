<script lang="ts">
  import { emotionLabel, i18n, t } from '../../lib/i18n/index.svelte';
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

  async function loadAssessment(locale: 'en' | 'fr' = i18n.locale) {
    try {
      assessment = await getCrisisAssessment(locale);
    } catch {
      assessment = null;
    }
  }

  $effect(() => {
    void loadAssessment(i18n.locale);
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
      safetyAckMessage = t('home.imOkayAck');
      await loadAssessment();
    } else {
      appStore.navigate('/crisis');
    }
  }

  async function handleFollowUpDone() {
    await completePostCrisisFollowup('Feeling steadier after checking in.');
    safetyAckMessage = t('home.followUpAck');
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
        <h2 id="im-okay-heading">{t('home.safetyHeading')}</h2>
        <ds-badge type="error">{t('home.safetyBadge')}</ds-badge>
      </div>
      <p class="mv-muted">{t('home.safetyDesc')}</p>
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
          {t('home.imOkayBtn')}
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => handleImOkay(false)}
        >
          {t('home.openSupportBtn')}
        </button>
      </div>
    </section>
  {/if}

  {#if assessment?.postCrisisFollowUpDue}
    <section class="mv-card" aria-labelledby="followup-heading">
      <div class="mv-section-header">
        <h2 id="followup-heading">{t('home.followUpHeading')}</h2>
        <ds-badge type="info">{t('home.followUpBadge')}</ds-badge>
      </div>
      <p class="mv-muted">{t('home.followUpDesc')}</p>
      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => appStore.navigate('/check-in')}
        >
          {t('home.recordGentle')}
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={handleFollowUpDone}
        >
          {t('home.feelingSteadier')}
        </button>
      </div>
    </section>
  {/if}

  <section class="mv-surface mv-hero" aria-label={t('home.heroAria')}>
    <mv-readiness-ring
      score={appStore.boot?.latestCheckIn?.readinessScore ?? null}
      baseline={appStore.boot?.baseline?.baselineAverage ?? null}
      locale={i18n.locale}
      size={220}
    ></mv-readiness-ring>

    <div class="mv-hero-actions">
      <h1>{t('home.title')}</h1>
      <p class="mv-muted">
        {#if appStore.boot?.latestCheckIn}
          {t('home.lastCheckIn')}
          <strong class="mv-capitalize">
            {emotionLabel(
              appStore.boot.latestCheckIn.confirmedEmotion ??
                appStore.boot.latestCheckIn.emotionDetected,
            )}
          </strong>
          ({appStore.boot.latestCheckIn.processingType})
        {:else}
          {t('home.speakHint')}
        {/if}
      </p>

      <div class="mv-button-row">
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => appStore.navigate('/check-in')}
        >
          {t('home.startCheckIn')}
        </button>

        <button
          type="button"
          class="mv-btn mv-touch-target"
          onclick={() => appStore.navigate('/history')}
        >
          {t('home.viewInsights')}
        </button>

        <button
          type="button"
          class="mv-btn mv-touch-target"
          disabled={pocBusy}
          onclick={verifyVault}
        >
          {pocBusy ? t('home.verifyingVault') : t('home.verifyVault')}
        </button>
      </div>
    </div>
  </section>

  {#if appStore.boot?.latestCheckIn}
    <mv-coach-card
      emotion={emotionLabel(
        appStore.boot.latestCheckIn.confirmedEmotion ??
          appStore.boot.latestCheckIn.emotionDetected,
      )}
      tone={appStore.activeTone}
      locale={i18n.locale}
      message={appStore.boot.latestCheckIn.coachResponse}
      processing-type={appStore.boot.latestCheckIn.processingType}
      secondary={appStore.boot.latestCheckIn.secondaryEmotions.map(emotionLabel).join(', ')}
    ></mv-coach-card>
  {/if}

  {#if pocReport}
    <article class="mv-card" aria-live="polite">
      <h2>Vault &amp; Edge Diagnostics</h2>
      <p class="mv-muted">
        SQLCipher AES-256:
        <strong>{pocReport.sqlcipherVerified ? 'OK' : t('app.webPreview')}</strong>
        · MFCC: <strong>{pocReport.mfccFrames}×{pocReport.mfccCoefficients}</strong> · Engine:
        <strong>{pocReport.mlEngine}</strong> ({pocReport.mlInferenceMs} ms)
      </p>
    </article>
  {/if}

  <section class="mv-card" aria-labelledby="recent-heading">
    <div class="mv-section-header">
      <h2 id="recent-heading">{t('home.recentTitle')}</h2>
      <div class="mv-controls">
        <ds-badge type="info">{appStore.recentCheckIns.length}</ds-badge>
        <button
          type="button"
          class="mv-btn"
          onclick={() => appStore.navigate('/history')}
        >
          {t('home.viewInsights')}
        </button>
      </div>
    </div>

    {#if appStore.recentCheckIns.length === 0}
      <p class="mv-muted">{t('home.noCheckIns')}</p>
    {:else}
      <ul class="mv-history-list">
        {#each appStore.recentCheckIns as item (item.id)}
          <li class="mv-history-item">
            <div>
              <strong class="mv-capitalize">
                {emotionLabel(item.confirmedEmotion ?? item.emotionDetected)}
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
