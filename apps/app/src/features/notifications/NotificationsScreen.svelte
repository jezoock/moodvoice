<script lang="ts">
  import { onMount } from 'svelte';
  import { i18n, t } from '../../lib/i18n/index.svelte';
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
  import { sendOsNotification } from '../../lib/tauri/nativePlugins';

  let settings = $state<NotificationSettings | null>(null);
  let widget = $state<WidgetSnapshot | null>(null);
  let feedback = $state<string | null>(null);

  // Interactive Quiet Hours / DND / Crisis Override policy tester
  let simCategory = $state<NotificationCategory>('morning_reminder');
  let simTime = $state('23:15');
  let simDnd = $state(true);
  let simResult = $state<NotificationEvaluation | null>(null);
  let osFeedback = $state<string | null>(null);

  onMount(async () => {
    const [s, w] = await Promise.all([getNotificationSettings(), getWidgetSnapshot()]);
    settings = s;
    widget = w;
  });

  async function persist(patch: Partial<NotificationSettings>) {
    if (!settings) return;
    const next = { ...settings, ...patch };
    settings = await saveNotificationSettings(next);
    feedback = t('notif.savedFeedback');
  }

  async function runSimulation() {
    osFeedback = null;
    const [h, m] = simTime.split(':').map(Number);
    simResult = await evaluateNotificationPolicy(
      simCategory,
      Number.isFinite(h) ? h : 23,
      Number.isFinite(m) ? m : 0,
      simDnd,
      i18n.locale,
    );
  }

  async function sendTestOsNotification() {
    osFeedback = null;
    const [h, m] = simTime.split(':').map(Number);
    const evaluation = await evaluateNotificationPolicy(
      simCategory,
      Number.isFinite(h) ? h : 23,
      Number.isFinite(m) ? m : 0,
      simDnd,
      i18n.locale,
    );
    simResult = evaluation;
    if (!evaluation.allowed) {
      osFeedback = t('notif.osHeld', { reason: evaluation.reason });
      return;
    }
    const dispatched = await sendOsNotification(evaluation.title, evaluation.body);
    if (dispatched.denied) {
      osFeedback = t('notif.osDenied');
    } else {
      osFeedback = t('notif.osSent', { title: evaluation.title });
    }
  }

  const baselineBadge = $derived.by(() => {
    if (!widget) return t('notif.baselineBuilding');
    switch (widget.baselineStatus) {
      case 'above':
        return t('notif.baselineAbove');
      case 'below':
        return t('notif.baselineBelow');
      case 'at':
        return t('notif.baselineAt');
      default:
        return t('notif.baselineBuilding');
    }
  });
</script>

<section class="mv-dashboard" aria-labelledby="notif-heading">
  <header class="mv-surface mv-card">
    <div class="mv-section-header">
      <div>
        <h1 id="notif-heading">{t('notif.title')}</h1>
        <p class="mv-muted">{t('notif.desc')}</p>
      </div>
      <ds-badge type="info">{t('notif.capBadge')}</ds-badge>
    </div>
  </header>

  {#if feedback}
    <ds-alert type="success" live>{feedback}</ds-alert>
  {/if}

  {#if settings}
    <section class="mv-card" aria-labelledby="notif-types-heading">
      <h2 id="notif-types-heading">{t('notif.typesHeading')}</h2>

      <div class="mv-notif-row">
        <label class="mv-checkbox-row">
          <input
            type="checkbox"
            checked={settings.morningReminderEnabled}
            onchange={e => persist({ morningReminderEnabled: e.currentTarget.checked })}
          />
          <span>
            <strong>{t('notif.morningTitle')}</strong> {t('notif.defaultOff')}
            <div class="mv-muted">{t('notif.morningDesc')}</div>
          </span>
        </label>
        {#if settings.morningReminderEnabled}
          <label class="mv-field mv-inline-field">
            <span>{t('notif.reminderTime')}</span>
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
            <strong>{t('notif.patternTitle')}</strong> {t('notif.defaultOff')}
            <div class="mv-muted">{t('notif.patternDesc')}</div>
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
            <strong>{t('notif.weeklyTitle')}</strong> {t('notif.defaultOff')}
            <div class="mv-muted">{t('notif.weeklyDesc')}</div>
          </span>
        </label>
        {#if settings.weeklySummaryEnabled}
          <label class="mv-field mv-inline-field">
            <span>{t('notif.deliveryDay')}</span>
            <select
              value={settings.weeklySummaryDay}
              onchange={e => persist({ weeklySummaryDay: e.currentTarget.value })}
            >
              <option value="sunday">{t('notif.day.sunday')}</option>
              <option value="monday">{t('notif.day.monday')}</option>
              <option value="friday">{t('notif.day.friday')}</option>
              <option value="saturday">{t('notif.day.saturday')}</option>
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
            <strong>{t('notif.crisisTitle')}</strong>
            <div class="mv-muted">{t('notif.crisisDesc')}</div>
          </span>
        </label>
        {#if !settings.crisisCheckInsEnabled}
          <ds-alert type="warning">{t('notif.crisisWarning')}</ds-alert>
        {/if}
      </div>
    </section>

    <section class="mv-card" aria-labelledby="quiet-hours-heading">
      <h2 id="quiet-hours-heading">{t('notif.quietHeading')}</h2>

      <label class="mv-checkbox-row">
        <input
          type="checkbox"
          checked={settings.respectSystemDnd}
          onchange={e => persist({ respectSystemDnd: e.currentTarget.checked })}
        />
        <span>
          <strong>{t('notif.dndTitle')}</strong>
          <div class="mv-muted">{t('notif.dndDesc')}</div>
        </span>
      </label>

      <label class="mv-checkbox-row">
        <input
          type="checkbox"
          checked={settings.quietHoursEnabled}
          onchange={e => persist({ quietHoursEnabled: e.currentTarget.checked })}
        />
        <span>
          <strong>{t('notif.quietHoursTitle')}</strong> {t('notif.quietHoursDefault')}
        </span>
      </label>

      {#if settings.quietHoursEnabled}
        <div class="mv-form-row">
          <label class="mv-field">
            <span>{t('notif.quietStart')}</span>
            <input
              type="time"
              value={settings.quietHoursStart}
              onchange={e => persist({ quietHoursStart: e.currentTarget.value })}
            />
          </label>
          <label class="mv-field">
            <span>{t('notif.quietEnd')}</span>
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
          <strong>{t('notif.overrideTitle')}</strong>
          <div class="mv-muted">{t('notif.overrideDesc')}</div>
        </span>
      </label>

      {#if !settings.crisisDndOverride}
        <ds-alert type="error">{t('notif.overrideWarning')}</ds-alert>
      {/if}
    </section>

    <section class="mv-card" aria-labelledby="policy-sim-heading">
      <h2 id="policy-sim-heading">{t('notif.simHeading')}</h2>
      <div class="mv-form-row">
        <label class="mv-field">
          <span>{t('notif.simType')}</span>
          <select bind:value={simCategory}>
            <option value="morning_reminder">{t('notif.simOptMorning')}</option>
            <option value="pattern_insight">{t('notif.simOptPattern')}</option>
            <option value="weekly_summary">{t('notif.simOptWeekly')}</option>
            <option value="crisis_check_in">{t('notif.simOptCrisis')}</option>
          </select>
        </label>
        <label class="mv-field">
          <span>{t('notif.simTime')}</span>
          <input type="time" bind:value={simTime} />
        </label>
      </div>
      <label class="mv-checkbox-row">
        <input type="checkbox" bind:checked={simDnd} />
        <span>{t('notif.simDnd')}</span>
      </label>
      <div class="mv-button-row">
        <button type="button" class="mv-btn mv-btn--primary mv-touch-target" onclick={runSimulation}>
          {t('notif.simEvaluate')}
        </button>
        <button type="button" class="mv-btn mv-touch-target" onclick={sendTestOsNotification}>
          {t('notif.simSendOs')}
        </button>
      </div>
      {#if simResult}
        <ds-alert type={simResult.allowed ? 'success' : 'info'} live>
          <strong>{simResult.allowed ? t('notif.simDelivered') : t('notif.simHeld')}</strong>
          {#if simResult.bypassesDnd} {t('notif.simOverrideActive')}{/if}: {simResult.reason} —
          <em>“{simResult.body}”</em> (<code>{simResult.deepLink}</code>)
        </ds-alert>
      {/if}
      {#if osFeedback}
        <ds-alert type="info" live>{osFeedback}</ds-alert>
      {/if}
    </section>
  {/if}

  {#if widget}
    <section class="mv-card" aria-labelledby="widget-preview-heading">
      <div class="mv-section-header">
        <div>
          <h2 id="widget-preview-heading">{t('notif.widgetHeading')}</h2>
          <p class="mv-muted">{t('notif.widgetDesc')}</p>
        </div>
        <ds-badge type="success">{t('notif.widgetBadge')}</ds-badge>
      </div>

      <div class="mv-widget-grid">
        <div class="mv-widget-card mv-widget-card--small">
          <span class="mv-muted">{t('notif.widgetSmall')}</span>
          {#if widget.hasCheckInToday && widget.readinessScore !== null}
            <strong class="mv-widget-score">{widget.readinessScore}<span>/10</span></strong>
            <span class="mv-muted">{baselineBadge}</span>
          {:else}
            <strong>{t('notif.widgetEmpty')}</strong>
            <span class="mv-muted">{t('notif.widgetTap')}</span>
          {/if}
        </div>

        <div class="mv-widget-card mv-widget-card--medium">
          <div class="mv-section-header">
            <span class="mv-muted">{t('notif.widgetMedium')}</span>
            <button
              type="button"
              class="mv-btn mv-btn--primary"
              onclick={() => appStore.navigate('/check-in')}
            >
              {t('notif.widgetCheckIn')}
            </button>
          </div>
          {#if widget.hasCheckInToday && widget.readinessScore !== null}
            <strong class="mv-widget-score">{widget.readinessScore}<span>/10</span></strong>
            <span class="mv-muted">
              {baselineBadge}
              {#if widget.lastCheckInIso}
                · {new Date(widget.lastCheckInIso).toLocaleTimeString(i18n.locale, {
                  hour: '2-digit',
                  minute: '2-digit',
                })}
              {/if}
            </span>
          {:else}
            <strong>{t('notif.widgetEmpty')}</strong>
            <span class="mv-muted">{widget.deepLinkCheckIn}</span>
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
