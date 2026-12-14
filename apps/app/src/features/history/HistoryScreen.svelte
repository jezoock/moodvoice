<script lang="ts">
  import { onMount } from 'svelte';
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

  async function load(days: 7 | 30) {
    periodDays = days;
    const [hist, intel] = await Promise.all([
      getCheckInHistory(days),
      getPatternIntelligence(days),
    ]);
    records = hist;
    intelligence = intel;
  }

  onMount(() => {
    load(30);
  });

  function formatDate(iso: string): string {
    return new Date(iso).toLocaleDateString(undefined, {
      weekday: 'short',
      month: 'short',
      day: 'numeric',
    });
  }

  function formatTime(iso: string): string {
    return new Date(iso).toLocaleTimeString(undefined, {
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
    breathingNotice = `Completed ${e.detail.cycles} calming breathing cycles (${e.detail.pattern}). Notice how your body feels now.`;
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
        label: new Date(item.timestamp).toLocaleDateString(undefined, { day: 'numeric' }),
        score: item.readinessScore,
        emotion: item.confirmedEmotion ?? item.emotionDetected,
      })),
  );
</script>

<section class="mv-dashboard" aria-labelledby="history-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="history-heading">Patterns, Insights &amp; Guidance</h1>
        <p class="mv-muted">
          Computed privately on-device from your encrypted SQLCipher vault — works 100% offline.
        </p>
      </div>
      <div class="mv-controls" role="group" aria-label="History timeframe">
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={periodDays === 7}
          onclick={() => load(7)}
        >
          7 Days
        </button>
        <button
          type="button"
          class="mv-btn mv-touch-target"
          class:mv-btn--active={periodDays === 30}
          onclick={() => load(30)}
        >
          30 Days
        </button>
      </div>
    </div>

    {#if appStore.isOffline}
      <ds-alert type="info">
        Offline local cache active ({periodDays}-day window). All history, trends, and guided
        breathing remain fully available without connectivity.
      </ds-alert>
    {/if}
  </header>

  {#if intelligence}
    <section class="mv-card" aria-labelledby="narrative-heading">
      <div class="mv-section-header">
        <h2 id="narrative-heading">{periodDays}-Day Narrative Summary</h2>
        <ds-badge type={intelligence.recovery.isDipping ? 'warning' : 'success'}>
          {intelligence.trendDirection.replaceAll('_', ' ')}
        </ds-badge>
      </div>

      <p>{intelligence.monthlyNarrative}</p>

      <div class="mv-stat-grid">
        <div class="mv-stat-tile">
          <span class="mv-muted">Average Readiness</span>
          <strong>
            {intelligence.averageReadiness !== null
              ? `${intelligence.averageReadiness} / 10`
              : '—'}
          </strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Dominant Emotion</span>
          <strong class="mv-capitalize">{intelligence.dominantEmotion ?? '—'}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Recovery Outlook</span>
          <strong>
            {intelligence.recovery.expectedRecoveryDays
              ? `~${intelligence.recovery.expectedRecoveryDays}d rebound`
              : 'At baseline'}
          </strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Check-Ins ({intelligence.periodDays}d)</span>
          <strong>{intelligence.checkInCount}</strong>
        </div>
      </div>

      <p class="mv-muted">{intelligence.recovery.guidance}</p>
    </section>

    <section class="mv-card" aria-label="Readiness score trend timeline">
      <mv-pattern-timeline
        heading="Readiness Score Timeline ({periodDays} days)"
        baseline={intelligence.averageReadiness}
        points={timelinePoints}
        onpointSelect={e => (expandedUuid = e.detail)}
      ></mv-pattern-timeline>
    </section>

    {#if intelligence.patterns.length > 0 || intelligence.triggers.length > 0}
      <div class="mv-option-grid">
        {#if intelligence.patterns.length > 0}
          <section class="mv-card" aria-labelledby="multi-day-heading">
            <h2 id="multi-day-heading">Multi-Day Patterns</h2>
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
            <h2 id="triggers-heading">Identified Triggers</h2>
            <ul class="mv-bullet-list">
              {#each intelligence.triggers as t}
                <li>
                  <strong>{t.triggerLabel}</strong>
                  ({t.impactDelta >= 0 ? `+${t.impactDelta}` : t.impactDelta} vs baseline) —
                  {t.description}
                </li>
              {/each}
            </ul>
          </section>
        {/if}
      </div>
    {/if}

    <section class="mv-card" aria-labelledby="guidance-heading">
      <h2 id="guidance-heading">Context-Aware Recommendations</h2>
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
      <h2 id="playlists-heading">Curated Music &amp; Soundscapes</h2>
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
                Open in {pl.provider}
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
        <h2 id="breathing-heading">Guided Breathing With Haptics</h2>
        <p class="mv-muted">
          Slow paced breathing reduces emotional activation in under two minutes.
        </p>
      </div>
      <ds-badge type="info">Works Offline</ds-badge>
    </div>

    {#if breathingNotice}
      <ds-alert type="success" live>{breathingNotice}</ds-alert>
    {/if}

    <mv-breathing-pacer
      pattern="calm"
      target-cycles={4}
      onbreathingPhase={handleBreathingPhase}
      onbreathingComplete={handleBreathingComplete}
    ></mv-breathing-pacer>
  </section>

  <section class="mv-card" aria-labelledby="entries-heading">
    <div class="mv-section-header">
      <h2 id="entries-heading">Check-In History ({records.length})</h2>
      <button
        type="button"
        class="mv-btn mv-btn--primary mv-touch-target"
        onclick={() => appStore.navigate('/check-in')}
      >
        New Check-In
      </button>
    </div>

    {#if records.length === 0}
      <p class="mv-muted">No check-ins recorded in the last {periodDays} days yet.</p>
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
                  {item.confirmedEmotion ?? item.emotionDetected}
                </strong>
                {#if item.secondaryEmotions.length > 0}
                  <span class="mv-muted"> · {item.secondaryEmotions.join(', ')}</span>
                {/if}
                <div class="mv-muted">
                  {formatDate(item.timestamp)} at {formatTime(item.timestamp)} ·
                  {item.processingType.toUpperCase()}
                </div>
              </div>
              <span class="mv-score-pill">{item.readinessScore}/10</span>
            </button>

            {#if expandedUuid === item.clientUuid}
              <div class="mv-history-detail">
                <p>{item.coachResponse}</p>
                <div class="mv-muted">
                  Intensity: {item.intensity} · Confidence: {Math.round(item.confidence * 100)}% ·
                  Tone: {item.toneLevel}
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
