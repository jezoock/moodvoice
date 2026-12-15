<script lang="ts">
  import {
    emotionLabel,
    i18n,
    intensityLabel,
    t,
    toneLabel,
  } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    getCheckInHistory,
    getPatternIntelligence,
    openExternalUri,
    type CheckInRecord,
    type PatternIntelligenceReport,
  } from '../../lib/tauri/client';

  let periodDays = $state<7 | 30>(30);
  let records = $state<CheckInRecord[]>([]);
  let intelligence = $state<PatternIntelligenceReport | null>(null);
  let expandedUuid = $state<string | null>(null);
  let breathingNotice = $state<string | null>(null);

  async function load(days: 7 | 30, locale: 'en' | 'fr') {
    const [hist, intel] = await Promise.all([
      getCheckInHistory(days),
      getPatternIntelligence(days, locale),
    ]);
    records = hist;
    intelligence = intel;
  }

  $effect(() => {
    void load(periodDays, i18n.locale);
  });

  function formatDate(iso: string): string {
    return new Date(iso).toLocaleDateString(i18n.locale, {
      weekday: 'short',
      month: 'short',
      day: 'numeric',
    });
  }

  function formatTime(iso: string): string {
    return new Date(iso).toLocaleTimeString(i18n.locale, {
      hour: '2-digit',
      minute: '2-digit',
    });
  }

  function handleBreathingPhase(e: CustomEvent<{ phase: string; seconds: number }>) {
    // Story 3.8: subtle synchronized haptics where supported
    if (typeof navigator !== 'undefined' && 'vibrate' in navigator) {
      const pulse = e.detail.phase === 'inhale' ? 40 : e.detail.phase === 'exhale' ? 25 : 15;
      navigator.vibrate(pulse);
    }
  }

  function handleBreathingComplete(e: CustomEvent<{ cycles: number; pattern: string }>) {
    breathingNotice = t('history.breathingDone', {
      cycles: e.detail.cycles,
      pattern: e.detail.pattern,
    });
  }

  function handleRecommendation(route: string | null, uri: string | null) {
    if (uri) {
      openExternalUri(uri);
      return;
    }
    if (route === '/history#breathing') {
      document.getElementById('breathing')?.scrollIntoView({ behavior: 'smooth' });
      return;
    }
    if (route === '/crisis') appStore.navigate('/crisis');
    else if (route === '/check-in') appStore.navigate('/check-in');
  }

  const timelinePoints = $derived(
    records
      .slice(0, 14)
      .reverse()
      .map(item => ({
        id: item.clientUuid,
        label: new Date(item.timestamp).toLocaleDateString(i18n.locale, { day: 'numeric' }),
        score: item.readinessScore,
        emotion: emotionLabel(item.confirmedEmotion ?? item.emotionDetected),
      })),
  );
</script>

<section class="mv-dashboard" aria-labelledby="history-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="history-heading">{t('history.title')}</h1>
        <p class="mv-muted">{t('history.desc')}</p>
      </div>
      <div class="mv-controls" role="group" aria-label={t('history.timeframeAria')}>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={periodDays === 7}
          onclick={() => (periodDays = 7)}
        >
          {t('history.days7')}
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={periodDays === 30}
          onclick={() => (periodDays = 30)}
        >
          {t('history.days30')}
        </button>
      </div>
    </div>

    {#if appStore.isOffline}
      <ds-alert type="info">{t('history.offlineBanner', { days: periodDays })}</ds-alert>
    {/if}
  </header>

  {#if intelligence}
    <section class="mv-card" aria-labelledby="narrative-heading">
      <div class="mv-section-header">
        <h2 id="narrative-heading">{t('history.narrativeHeading', { days: periodDays })}</h2>
        <ds-badge type={intelligence.recovery.isDipping ? 'warning' : 'success'}>
          {intelligence.trendDirection.replaceAll('_', ' ')}
        </ds-badge>
      </div>

      <p>{intelligence.monthlyNarrative}</p>

      <div class="mv-stat-grid">
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('history.avgReadiness')}</span>
          <strong>
            {intelligence.averageReadiness !== null
              ? `${intelligence.averageReadiness} / 10`
              : '—'}
          </strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('history.dominantEmotion')}</span>
          <strong class="mv-capitalize">
            {intelligence.dominantEmotion ? emotionLabel(intelligence.dominantEmotion) : '—'}
          </strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('history.recoveryOutlook')}</span>
          <strong>
            {intelligence.recovery.expectedRecoveryDays
              ? t('history.rebound', { days: intelligence.recovery.expectedRecoveryDays })
              : t('history.atBaseline')}
          </strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">{t('history.checkInsCount', { days: intelligence.periodDays })}</span>
          <strong>{intelligence.checkInCount}</strong>
        </div>
      </div>

      <p class="mv-muted">{intelligence.recovery.guidance}</p>
    </section>

    <section class="mv-card" aria-label={t('history.timelineAria')}>
      <mv-pattern-timeline
        heading={t('history.timelineHeading', { days: periodDays })}
        baseline={intelligence.averageReadiness}
        points={timelinePoints}
        locale={i18n.locale}
        onpointSelect={e => (expandedUuid = e.detail)}
      ></mv-pattern-timeline>
    </section>

    {#if intelligence.patterns.length > 0 || intelligence.triggers.length > 0}
      <div class="mv-option-grid">
        {#if intelligence.patterns.length > 0}
          <section class="mv-card" aria-labelledby="multi-day-heading">
            <h2 id="multi-day-heading">{t('history.multiDayHeading')}</h2>
            <ul class="mv-bullet-list">
              {#each intelligence.patterns as p}
                <li>
                  <strong>{p.title}</strong> — {p.narrative}
                </li>
              {/each}
            </ul>
          </section>
        {/if}

        {#if intelligence.triggers.length > 0}
          <section class="mv-card" aria-labelledby="triggers-heading">
            <h2 id="triggers-heading">{t('history.triggersHeading')}</h2>
            <ul class="mv-bullet-list">
              {#each intelligence.triggers as tItem}
                <li>
                  <strong>{tItem.triggerLabel}</strong>
                  ({tItem.impactDelta >= 0 ? `+${tItem.impactDelta}` : tItem.impactDelta}{' '}
                  {t('history.vsBaseline')}) —
                  {tItem.description}
                </li>
              {/each}
            </ul>
          </section>
        {/if}
      </div>
    {/if}

    <section class="mv-card" aria-labelledby="guidance-heading">
      <h2 id="guidance-heading">{t('history.guidanceHeading')}</h2>
      <div class="mv-option-grid">
        {#each intelligence.recommendations as rec (rec.id)}
          <article class="mv-stat-tile">
            <strong class="mv-capitalize">{rec.title}</strong>
            <p class="mv-muted">{rec.description}</p>
            <div>
              <button
                type="button"
                class="mv-btn mv-touch-target"
                onclick={() => handleRecommendation(rec.actionRoute, rec.externalUri)}
              >
                {rec.actionLabel}
              </button>
            </div>
          </article>
        {/each}
      </div>
    </section>

    <section class="mv-card" aria-labelledby="playlists-heading">
      <h2 id="playlists-heading">{t('history.playlistsHeading')}</h2>
      <div class="mv-option-grid">
        {#each intelligence.playlists as pl (pl.id)}
          <article class="mv-stat-tile">
            <div class="mv-section-header">
              <strong>{pl.title}</strong>
              <ds-badge type="info">{pl.provider}</ds-badge>
            </div>
            <span class="mv-muted">{pl.moodTarget} — {pl.description}</span>
            <div>
              <button
                type="button"
                class="mv-btn mv-touch-target"
                onclick={() => openExternalUri(pl.uri)}
              >
                {t('history.openProvider', { provider: pl.provider })}
              </button>
            </div>
          </article>
        {/each}
      </div>
    </section>
  {/if}

  <section id="breathing" class="mv-card" aria-labelledby="breathing-heading">
    <div class="mv-section-header">
      <div>
        <h2 id="breathing-heading">{t('history.breathingHeading')}</h2>
        <p class="mv-muted">{t('history.breathingDesc')}</p>
      </div>
      <ds-badge type="info">{t('history.worksOffline')}</ds-badge>
    </div>

    {#if breathingNotice}
      <ds-alert type="success" live>{breathingNotice}</ds-alert>
    {/if}

    <mv-breathing-pacer
      pattern="calm"
      target-cycles={4}
      locale={i18n.locale}
      onbreathingPhase={handleBreathingPhase}
      onbreathingComplete={handleBreathingComplete}
    ></mv-breathing-pacer>
  </section>

  <section class="mv-card" aria-labelledby="entries-heading">
    <div class="mv-section-header">
      <h2 id="entries-heading">{t('history.logHeading', { count: records.length })}</h2>
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        onclick={() => appStore.navigate('/check-in')}
      >
        {t('nav.checkIn')}
      </button>
    </div>

    {#if records.length === 0}
      <p class="mv-muted">{t('history.logEmpty', { days: periodDays })}</p>
    {:else}
      <ul class="mv-history-list">
        {#each records as item (item.clientUuid)}
          <li class="mv-history-entry">
            <button
              type="button"
              class="mv-history-toggle mv-touch-target"
              aria-expanded={expandedUuid === item.clientUuid}
              onclick={() =>
                (expandedUuid = expandedUuid === item.clientUuid ? null : item.clientUuid)}
            >
              <div>
                <strong class="mv-capitalize">
                  {emotionLabel(item.confirmedEmotion ?? item.emotionDetected)}
                </strong>
                {#if item.secondaryEmotions.length > 0}
                  <span class="mv-muted">
                    · {item.secondaryEmotions.map(emotionLabel).join(', ')}
                  </span>
                {/if}
                <div class="mv-muted">
                  {formatDate(item.timestamp)} · {formatTime(item.timestamp)} ·
                  {item.processingType.toUpperCase()}
                </div>
              </div>
              <span class="mv-score-pill">{item.readinessScore}/10</span>
            </button>

            {#if expandedUuid === item.clientUuid}
              <div class="mv-history-detail">
                <p>{item.coachResponse}</p>
                <div class="mv-muted">
                  {t('checkin.intensity', { value: intensityLabel(item.intensity) })} ·
                  {t('checkin.confidence', { pct: Math.round(item.confidence * 100) })} ·
                  {toneLabel(item.toneLevel)}
                </div>
                {#if item.userNotes}
                  <p class="mv-muted"><strong>Note:</strong> {item.userNotes}</p>
                {/if}
              </div>
            {/if}
          </li>
        {/each}
      </ul>
    {/if}
  </section>
</section>

<style>
  .mv-stat-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(145px, 1fr));
    gap: 0.75rem;
  }

  .mv-stat-tile {
    padding: 0.85rem;
    border-radius: 12px;
    background: var(--mv-bg-surface);
    border: 1px solid var(--mv-border-subtle);
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
  }

  .mv-stat-tile strong {
    font-size: 1.05rem;
  }

  .mv-history-entry {
    border-bottom: 1px solid var(--mv-border-subtle);
    padding: 0.4rem 0;
  }

  .mv-history-entry:last-child {
    border-bottom: 0;
  }

  .mv-history-toggle {
    width: 100%;
    background: transparent;
    border: 0;
    color: var(--mv-text-primary);
    text-align: left;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 0.75rem;
    padding: 0.45rem 0;
    cursor: pointer;
  }

  .mv-history-detail {
    padding: 0.65rem 0.85rem;
    margin-bottom: 0.5rem;
    border-radius: 10px;
    background: var(--mv-bg-surface);
    display: flex;
    flex-direction: column;
    gap: 0.4rem;
  }

  .mv-history-detail p {
    margin: 0;
  }
</style>
