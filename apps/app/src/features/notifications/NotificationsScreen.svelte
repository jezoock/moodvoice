<script lang="ts">
  import { onMount } from 'svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    evaluateNotificationPolicy,
    getNotificationSettings,
    getWidgetSnapshot,
    saveNotificationSettings,
    type NotificationCategory,
    type NotificationEvaluation,
    type NotificationSettings,
    type WidgetSnapshot,
  } from '../../lib/tauri/client';

  let settings = $state<NotificationSettings | null>(null);
  let widget = $state<WidgetSnapshot | null>(null);
  let feedback = $state<string | null>(null);

  // Interactive Quiet Hours / DND / Crisis Override policy tester
  let simCategory = $state<NotificationCategory>('morning_reminder');
  let simTime = $state('23:15');
  let simDnd = $state(true);
  let simResult = $state<NotificationEvaluation | null>(null);

  onMount(async () => {
    const [s, w] = await Promise.all([getNotificationSettings(), getWidgetSnapshot()]);
    settings = s;
    widget = w;
  });

  async function persist(patch: Partial<NotificationSettings>) {
    if (!settings) return;
    const next = { ...settings, ...patch };
    settings = await saveNotificationSettings(next);
    feedback = 'Notification settings saved immediately to your encrypted SQLCipher vault.';
  }

  async function runSimulation() {
    const [h, m] = simTime.split(':').map(Number);
    simResult = await evaluateNotificationPolicy(
      simCategory,
      Number.isFinite(h) ? h : 23,
      Number.isFinite(m) ? m : 0,
      simDnd,
    );
  }

  const baselineBadge = $derived.by(() => {
    if (!widget) return 'Building baseline';
    switch (widget.baselineStatus) {
      case 'above':
        return 'Above usual baseline';
      case 'below':
        return 'Below usual baseline';
      case 'at':
        return 'Right at baseline';
      default:
        return 'Building baseline';
    }
  });
</script>

<section class="mv-dashboard" aria-labelledby="notif-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="notif-heading">Notifications, Quiet Hours &amp; Widgets</h1>
        <p class="mv-muted">
          Quiet Coach philosophy: non-urgent reminders are OFF by default, capped at 1 per day, and
          never interrupt Quiet Hours or Do Not Disturb.
        </p>
      </div>
      <ds-badge type="info">Max 1 Non-Crisis / Day</ds-badge>
    </div>
  </header>

  {#if feedback}
    <ds-alert type="success" live>{feedback}</ds-alert>
  {/if}

  {#if settings}
    <section class="mv-card" aria-labelledby="notif-types-heading">
      <h2 id="notif-types-heading">Notification Types (Stories 6.1–6.4)</h2>

      <div class="mv-notif-row">
        <label class="mv-checkbox-row">
          <input
            type="checkbox"
            checked={settings.morningReminderEnabled}
            onchange={e => persist({ morningReminderEnabled: e.currentTarget.checked })}
          />
          <span>
            <strong>Morning Readiness Reminder</strong> (Default: OFF)
            <div class="mv-muted">“Good morning. Ready for your check-in?” — opens check-in flow.</div>
          </span>
        </label>
        {#if settings.morningReminderEnabled}
          <label class="mv-field mv-inline-field">
            <span>Reminder Time</span>
            <input
              type="time"
              value={settings.morningReminderTime}
              onchange={e => persist({ morningReminderTime: e.currentTarget.value })}
            />
          </label>
        {/if}
      </div>

      <div class="mv-notif-row">
        <label class="mv-checkbox-row">
          <input
            type="checkbox"
            checked={settings.patternInsightsEnabled}
            onchange={e => persist({ patternInsightsEnabled: e.currentTarget.checked })}
          />
          <span>
            <strong>Pattern Insight Notifications</strong> (Default: OFF)
            <div class="mv-muted">
              Helpful, non-alarming nudges when multi-day patterns emerge (max 1 per day).
            </div>
          </span>
        </label>
      </div>

      <div class="mv-notif-row">
        <label class="mv-checkbox-row">
          <input
            type="checkbox"
            checked={settings.weeklySummaryEnabled}
            onchange={e => persist({ weeklySummaryEnabled: e.currentTarget.checked })}
          />
          <span>
            <strong>Weekly Emotional Summary</strong> (Default: OFF)
            <div class="mv-muted">“Your weekly emotional summary is ready” — average &amp; trend recap.</div>
          </span>
        </label>
        {#if settings.weeklySummaryEnabled}
          <label class="mv-field mv-inline-field">
            <span>Delivery Day</span>
            <select
              value={settings.weeklySummaryDay}
              onchange={e => persist({ weeklySummaryDay: e.currentTarget.value })}
            >
              <option value="sunday">Sunday Evening</option>
              <option value="monday">Monday Morning</option>
              <option value="friday">Friday Evening</option>
              <option value="saturday">Saturday</option>
            </select>
          </label>
        {/if}
      </div>

      <div class="mv-notif-row">
        <label class="mv-checkbox-row">
          <input
            type="checkbox"
            checked={settings.crisisCheckInsEnabled}
            onchange={e => persist({ crisisCheckInsEnabled: e.currentTarget.checked })}
          />
          <span>
            <strong>Crisis Check-Ins (“I'm Okay” Safety Prompts)</strong>
            <div class="mv-muted">Recommended ON so gentle safety checks reach you during acute strain.</div>
          </span>
        </label>
        {#if !settings.crisisCheckInsEnabled}
          <ds-alert type="warning">
            Warning: Crisis check-in notifications are disabled. You can still reach Support anytime
            via the 1-tap crisis button.
          </ds-alert>
        {/if}
      </div>
    </section>

    <section class="mv-card" aria-labelledby="quiet-hours-heading">
      <h2 id="quiet-hours-heading">Quiet Hours, DND &amp; Crisis Override (Stories 6.5–6.6)</h2>

      <label class="mv-checkbox-row">
        <input
          type="checkbox"
          checked={settings.respectSystemDnd}
          onchange={e => persist({ respectSystemDnd: e.currentTarget.checked })}
        />
        <span>
          <strong>Respect System Do Not Disturb</strong>
          <div class="mv-muted">
            Non-crisis notifications are held until DND ends; stale items (&gt; 24h) are discarded.
          </div>
        </span>
      </label>

      <label class="mv-checkbox-row">
        <input
          type="checkbox"
          checked={settings.quietHoursEnabled}
          onchange={e => persist({ quietHoursEnabled: e.currentTarget.checked })}
        />
        <span>
          <strong>App Quiet Hours</strong> (Default: 22:00 – 07:00)
        </span>
      </label>

      {#if settings.quietHoursEnabled}
        <div class="mv-form-row">
          <label class="mv-field">
            <span>Quiet Hours Start</span>
            <input
              type="time"
              value={settings.quietHoursStart}
              onchange={e => persist({ quietHoursStart: e.currentTarget.value })}
            />
          </label>
          <label class="mv-field">
            <span>Quiet Hours End</span>
            <input
              type="time"
              value={settings.quietHoursEnd}
              onchange={e => persist({ quietHoursEnd: e.currentTarget.value })}
            />
          </label>
        </div>
      {/if}

      <label class="mv-checkbox-row">
        <input
          type="checkbox"
          checked={settings.crisisDndOverride}
          onchange={e => persist({ crisisDndOverride: e.currentTarget.checked })}
        />
        <span>
          <strong>Crisis Notification Override (Bypass Quiet Hours &amp; DND)</strong>
          <div class="mv-muted">
            Uses Android high-priority channel &amp; iOS Critical Alert entitlement so safety prompts
            always reach you.
          </div>
        </span>
      </label>

      {#if !settings.crisisDndOverride}
        <ds-alert type="error">
          Safety Warning: Disabling Crisis Override means “I'm Okay” prompts and post-crisis checks
          will be silenced during Quiet Hours or Do Not Disturb.
        </ds-alert>
      {/if}
    </section>

    <section class="mv-card" aria-labelledby="policy-sim-heading">
      <h2 id="policy-sim-heading">Test Quiet Hours &amp; DND Policy</h2>
      <div class="mv-form-row">
        <label class="mv-field">
          <span>Notification Type</span>
          <select bind:value={simCategory}>
            <option value="morning_reminder">Morning Reminder</option>
            <option value="pattern_insight">Pattern Insight</option>
            <option value="weekly_summary">Weekly Summary</option>
            <option value="crisis_check_in">Crisis Check-In</option>
          </select>
        </label>
        <label class="mv-field">
          <span>Simulated Local Time</span>
          <input type="time" bind:value={simTime} />
        </label>
      </div>
      <label class="mv-checkbox-row">
        <input type="checkbox" bind:checked={simDnd} />
        <span>Simulate Device Do Not Disturb ON</span>
      </label>
      <div>
        <button type="button" class="mv-btn mv-btn--primary mv-touch-target" onclick={runSimulation}>
          Evaluate Policy
        </button>
      </div>
      {#if simResult}
        <ds-alert type={simResult.allowed ? 'success' : 'info'} live>
          <strong>{simResult.allowed ? 'Delivered' : 'Held'}</strong>
          {#if simResult.bypassesDnd} (Crisis Override Active){/if}: {simResult.reason} —
          <em>“{simResult.body}”</em> (<code>{simResult.deepLink}</code>)
        </ds-alert>
      {/if}
    </section>
  {/if}

  {#if widget}
    <section class="mv-card" aria-labelledby="widget-preview-heading">
      <div class="mv-section-header">
        <div>
          <h2 id="widget-preview-heading">Home Screen Widget Preview (iOS WidgetKit &amp; Android Glance)</h2>
          <p class="mv-muted">
            Privacy-first: displays ONLY Readiness Score &amp; baseline direction — zero emotional
            labels or private notes ever appear on your lock/home screen (Stories 6.7 &amp; 6.8).
          </p>
        </div>
        <ds-badge type="success">Updates &lt; 5s</ds-badge>
      </div>

      <div class="mv-widget-grid">
        <div class="mv-widget-card mv-widget-card--small">
          <span class="mv-muted">MoodVoice · Small</span>
          {#if widget.hasCheckInToday && widget.readinessScore !== null}
            <strong class="mv-widget-score">{widget.readinessScore}<span>/10</span></strong>
            <span class="mv-muted">{baselineBadge}</span>
          {:else}
            <strong>No check-in today</strong>
            <span class="mv-muted">Tap to check in</span>
          {/if}
        </div>

        <div class="mv-widget-card mv-widget-card--medium">
          <div class="mv-section-header">
            <span class="mv-muted">MoodVoice · Medium / Resizable</span>
            <button
              type="button"
              class="mv-btn mv-btn--primary"
              onclick={() => appStore.navigate('/check-in')}
            >
              Check In
            </button>
          </div>
          {#if widget.hasCheckInToday && widget.readinessScore !== null}
            <strong class="mv-widget-score">{widget.readinessScore}<span>/10</span></strong>
            <span class="mv-muted">
              {baselineBadge}
              {#if widget.lastCheckInIso}
                · {new Date(widget.lastCheckInIso).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
              {/if}
            </span>
          {:else}
            <strong>No check-in today</strong>
            <span class="mv-muted">Deep links directly to voice check-in ({widget.deepLinkCheckIn})</span>
          {/if}
        </div>
      </div>
    </section>
  {/if}
</section>

<style>
  .mv-notif-row {
    display: flex;
    flex-direction: column;
    gap: 0.6rem;
    padding: 0.75rem 0;
    border-bottom: 1px solid var(--mv-border-subtle);
  }

  .mv-notif-row:last-child {
    border-bottom: 0;
  }

  .mv-inline-field {
    max-width: 220px;
    margin-left: 2rem;
  }

  .mv-widget-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
    gap: 1rem;
  }

  .mv-widget-card {
    padding: 1.15rem;
    border-radius: 20px;
    background: var(--mv-bg-surface);
    border: 1px solid var(--mv-border-subtle);
    box-shadow: var(--mv-shadow-soft);
    display: flex;
    flex-direction: column;
    gap: 0.45rem;
  }

  .mv-widget-score {
    font-size: 2.2rem;
    line-height: 1.1;
    font-variant-numeric: tabular-nums;
  }

  .mv-widget-score span {
    font-size: 1rem;
    color: var(--mv-text-secondary);
    margin-left: 0.2rem;
  }
</style>
