<script lang="ts">
  import { onMount } from 'svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    getCachedPatternSummary,
    getCheckInHistory,
    type CachedPatternSummary,
    type CheckInRecord,
  } from '../../lib/tauri/client';

  let periodDays = $state<7 | 30>(7);
  let records = $state<CheckInRecord[]>([]);
  let summary = $state<CachedPatternSummary | null>(null);
  let expandedId = $state<number | null>(null);

  async function load(days: 7 | 30) {
    periodDays = days;
    const [hist, pat] = await Promise.all([
      getCheckInHistory(days),
      getCachedPatternSummary(days, !appStore.isOffline),
    ]);
    records = hist;
    summary = pat;
  }

  onMount(() => {
    load(7);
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

  const timelineBars = $derived(records.slice(0, 14).reverse());
</script>

<section class="mv-dashboard" aria-labelledby="history-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="history-heading">History &amp; Readiness Trends</h1>
        <p class="mv-muted">
          Loaded directly from your encrypted local SQLCipher vault — always available offline.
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
        Offline local cache active ({periodDays}-day window). Showing encrypted on-device records
        without needing connectivity.
      </ds-alert>
    {/if}
  </header>

  {#if summary}
    <section class="mv-card" aria-labelledby="patterns-heading">
      <div class="mv-section-header">
        <h2 id="patterns-heading">Cached Pattern Insights</h2>
        <ds-badge type={appStore.isOffline ? 'warning' : 'success'}>
          {appStore.isOffline ? 'Offline Cache' : 'Local SQLCipher'}
        </ds-badge>
      </div>

      <div class="mv-stat-grid">
        <div class="mv-stat-tile">
          <span class="mv-muted">Average Readiness</span>
          <strong>
            {summary.averageReadiness !== null ? `${summary.averageReadiness} / 10` : '—'}
          </strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Dominant Emotion</span>
          <strong class="mv-capitalize">{summary.dominantEmotion ?? '—'}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Trend</span>
          <strong class="mv-capitalize">{summary.trendDirection.replaceAll('_', ' ')}</strong>
        </div>
        <div class="mv-stat-tile">
          <span class="mv-muted">Check-Ins ({summary.periodDays}d)</span>
          <strong>{summary.checkInCount}</strong>
        </div>
      </div>

      <p class="mv-muted">{summary.note}</p>
    </section>
  {/if}

  {#if timelineBars.length > 0}
    <section class="mv-card" aria-labelledby="readiness-timeline-heading">
      <div class="mv-section-header">
        <h2 id="readiness-timeline-heading">Readiness Score Timeline</h2>
        <span class="mv-muted">Scale 1–10</span>
      </div>

      <div class="mv-timeline" role="img" aria-label="Readiness score bars over recent check-ins">
        {#each timelineBars as item (item.clientUuid)}
          <div class="mv-timeline__col">
            <span class="mv-timeline__val">{item.readinessScore}</span>
            <div class="mv-timeline__track">
              <div
                class="mv-timeline__bar"
                style="height: {Math.max(12, item.readinessScore * 10)}%"
              ></div>
            </div>
            <span class="mv-timeline__label">
              {new Date(item.timestamp).toLocaleDateString(undefined, { day: 'numeric' })}
            </span>
          </div>
        {/each}
      </div>
    </section>
  {/if}

  <section class="mv-card" aria-labelledby="entries-heading">
    <div class="mv-section-header">
      <h2 id="entries-heading">Check-In Entries</h2>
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
              aria-expanded={expandedId === item.id}
              onclick={() => (expandedId = expandedId === item.id ? null : item.id)}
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

            {#if expandedId === item.id}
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
    grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
    gap: 0.75rem;
  }

  .mv-stat-tile {
    padding: 0.85rem;
    border-radius: 12px;
    background: var(--mv-bg-surface);
    border: 1px solid var(--mv-border-subtle);
    display: flex;
    flex-direction: column;
    gap: 0.25rem;
  }

  .mv-stat-tile strong {
    font-size: 1.15rem;
  }

  .mv-timeline {
    display: grid;
    grid-auto-flow: column;
    grid-auto-columns: minmax(28px, 1fr);
    gap: 0.5rem;
    align-items: end;
    min-height: 150px;
    padding-top: 0.5rem;
  }

  .mv-timeline__col {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.3rem;
  }

  .mv-timeline__val,
  .mv-timeline__label {
    font-size: 0.75rem;
    color: var(--mv-text-secondary);
    font-variant-numeric: tabular-nums;
  }

  .mv-timeline__track {
    width: 100%;
    max-width: 28px;
    height: 100px;
    border-radius: 999px;
    background: var(--mv-bg-surface);
    border: 1px solid var(--mv-border-subtle);
    display: flex;
    align-items: flex-end;
    overflow: hidden;
  }

  .mv-timeline__bar {
    width: 100%;
    border-radius: 999px;
    background: var(--ds-color-primary-base);
    transition: height var(--mv-motion-duration, 250ms) ease;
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
