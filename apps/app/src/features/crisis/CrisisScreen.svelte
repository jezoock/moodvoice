<script lang="ts">
  import { onMount } from 'svelte';
  import { i18n, t } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    getCrisisHotlines,
    getProfessionalResources,
    getTrustedContacts,
    notifyTrustedCircle,
    openExternalUri,
    saveTrustedContacts,
    type CrisisHotline,
    type ProfessionalResource,
    type TrustedContact,
  } from '../../lib/tauri/client';

  let country = $state<'FR' | 'US' | 'UK' | 'ALL'>('FR');
  let hotlines = $state<CrisisHotline[]>([]);
  let proResources = $state<ProfessionalResource[]>([]);
  let contacts = $state<TrustedContact[]>([]);
  let showAddContact = $state(false);
  let newName = $state('');
  let newPhone = $state('');
  let newRelation = $state(t('tc.defaultRelation'));
  let newTier = $state<TrustedContact['notificationTier']>('crisis_only');
  let confirmNotify = $state(false);
  let alertFeedback = $state<string | null>(null);
  let alertBusy = $state(false);

  async function loadRegional(code: string, locale: 'en' | 'fr') {
    const [h, pro] = await Promise.all([
      getCrisisHotlines(code),
      getProfessionalResources(code, locale),
    ]);
    hotlines = h;
    proResources = pro;
  }

  function cleanPhone(phone: string): string {
    return phone.replaceAll(/\s+/g, '');
  }

  $effect(() => {
    void loadRegional(country, i18n.locale);
  });

  onMount(async () => {
    try {
      contacts = await getTrustedContacts();
    } catch {
      contacts = [];
    }
  });

  async function addContact(e: SubmitEvent) {
    e.preventDefault();
    if (!newName.trim() || !newPhone.trim() || contacts.length >= 5) return;
    const next: TrustedContact[] = [
      ...contacts,
      {
        id: crypto.randomUUID(),
        name: newName.trim(),
        phone: newPhone.trim(),
        relationship: newRelation.trim() || t('tc.defaultRelation'),
        notificationTier: newTier,
      },
    ];
    await saveTrustedContacts(next);
    contacts = next;
    newName = '';
    newPhone = '';
    showAddContact = false;
  }

  async function removeContact(id: string) {
    const next = contacts.filter(c => c.id !== id);
    await saveTrustedContacts(next);
    contacts = next;
  }

  async function dispatchTrustedCircleAlert() {
    alertBusy = true;
    alertFeedback = null;
    try {
      const alertMessage =
        i18n.locale === 'fr'
          ? 'Je traverse un moment difficile et je souhaitais contacter mon Cercle de confiance.'
          : "I'm going through a difficult moment and wanted to reach out to my Trusted Circle.";
      const res = await notifyTrustedCircle(alertMessage, 'high', true);
      confirmNotify = false;
      alertFeedback = res.fallbackManualSms
        ? t('crisis.alertFallback')
        : t('crisis.alertSent', {
            count: res.sentCount,
            channels: res.deliveredChannels.join(', '),
          });
    } catch (err) {
      alertFeedback = err instanceof Error ? err.message : String(err);
    } finally {
      alertBusy = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="crisis-heading">
  <header class="mv-flow-header">
    <ds-badge type="error">{t('crisis.badge')}</ds-badge>
    <h1 id="crisis-heading">{t('crisis.title')}</h1>
    <p class="mv-muted">{t('crisis.desc')}</p>
  </header>

  <div class="mv-controls" role="group" aria-label={t('crisis.regionAria')}>
    {#each ['FR', 'US', 'UK', 'ALL'] as code}
      <button
        type="button"
        class="mv-btn mv-touch-target"
        class:mv-btn--active={country === code}
        onclick={() => {
          country = code as typeof country;
        }}
      >
        {code}
      </button>
    {/each}
  </div>

  <div class="mv-hotline-list">
    {#each hotlines as line}
      <button
        type="button"
        class="mv-hotline-btn mv-crisis-target"
        onclick={() => openExternalUri(line.actionUri)}
      >
        <strong>{line.name} — {line.number}</strong>
        <span class="mv-muted">{line.description}</span>
      </button>
    {/each}
  </div>

  <section class="mv-card" aria-labelledby="trusted-circle-heading">
    <div class="mv-section-header">
      <h2 id="trusted-circle-heading">{t('crisis.trustedHeading', { count: contacts.length })}</h2>
      <div class="mv-controls">
        <ds-badge type="info">{t('crisis.localEncBadge')}</ds-badge>
        {#if contacts.length < 5}
          <button
            type="button"
            class="mv-btn"
            onclick={() => (showAddContact = !showAddContact)}
          >
            {showAddContact ? t('app.cancel') : t('crisis.addContact')}
          </button>
        {/if}
      </div>
    </div>

    {#if alertFeedback}
      <ds-alert type="info" live>{alertFeedback}</ds-alert>
    {/if}

    {#if showAddContact}
      <form class="mv-form" onsubmit={addContact}>
        <div class="mv-form-row">
          <label class="mv-field">
            <span>{t('tc.name')}</span>
            <input type="text" required bind:value={newName} placeholder="Maya" />
          </label>
          <label class="mv-field">
            <span>{t('tc.phone')}</span>
            <input type="tel" required bind:value={newPhone} placeholder="+33 6 12 34 56 78" />
          </label>
        </div>
        <div class="mv-form-row">
          <label class="mv-field">
            <span>{t('tc.relationship')}</span>
            <input type="text" bind:value={newRelation} placeholder={t('tc.relationshipPlaceholder')} />
          </label>
          <label class="mv-field">
            <span>{t('tc.alertTier')}</span>
            <select bind:value={newTier}>
              <option value="crisis_only">{t('tc.tier.crisis_only')}</option>
              <option value="elevated_concern">{t('tc.tier.elevated_concern')}</option>
              <option value="all_alerts">{t('tc.tier.all_alerts')}</option>
            </select>
          </label>
        </div>
        <button type="submit" class="mv-btn mv-btn--primary mv-touch-target">
          {t('crisis.saveEncrypted')}
        </button>
      </form>
    {/if}

    {#if contacts.length === 0}
      <p class="mv-muted">{t('crisis.noContacts')}</p>
    {:else}
      {#if appStore.isOffline}
        <p class="mv-muted">{t('crisis.offlineContacts')}</p>
      {/if}

      {#if !confirmNotify}
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => (confirmNotify = true)}
        >
          {t('crisis.sendAlertBtn', { count: contacts.length })}
        </button>
      {:else}
        <div class="mv-hotline-btn">
          <strong>{t('crisis.confirmTitle')}</strong>
          <span class="mv-muted">{t('crisis.confirmDesc')}</span>
          <div class="mv-button-row">
            <button
              type="button"
              class="mv-btn mv-btn--primary mv-touch-target"
              disabled={alertBusy}
              onclick={dispatchTrustedCircleAlert}
            >
              {alertBusy ? t('crisis.sending') : t('crisis.confirmNow')}
            </button>
            <button
              type="button"
              class="mv-btn mv-touch-target"
              onclick={() => (confirmNotify = false)}
            >
              {t('app.cancel')}
            </button>
          </div>
        </div>
      {/if}

      <div class="mv-hotline-list">
        {#each contacts as c (c.id)}
          <div class="mv-hotline-btn">
            <div class="mv-section-header">
              <strong>{c.name} ({c.relationship})</strong>
              <button type="button" class="mv-btn" onclick={() => removeContact(c.id)}>
                {t('app.remove')}
              </button>
            </div>
            <span class="mv-muted">
              {c.phone} · {t(`tc.tier.${c.notificationTier}`)}
            </span>
            <div class="mv-button-row">
              <button
                type="button"
                class="mv-btn mv-btn--primary mv-touch-target"
                onclick={() => openExternalUri(`tel:${cleanPhone(c.phone)}`)}
              >
                {t('crisis.callName', { name: c.name })}
              </button>
              <button
                type="button"
                class="mv-btn mv-touch-target"
                onclick={() =>
                  openExternalUri(
                    `sms:${cleanPhone(c.phone)}?body=${encodeURIComponent(
                      "Hi, I'm having a rough moment and could use some support.",
                    )}`,
                  )}
              >
                {t('crisis.sendSms')}
              </button>
            </div>
          </div>
        {/each}
      </div>
    {/if}
  </section>

  <section class="mv-card" aria-labelledby="pro-resources-heading">
    <h2 id="pro-resources-heading">{t('crisis.proHeading')}</h2>
    <p class="mv-muted">{t('crisis.proDesc')}</p>
    <div class="mv-hotline-list">
      {#each proResources as pro}
        <button
          type="button"
          class="mv-hotline-btn mv-touch-target"
          onclick={() => openExternalUri(pro.uri)}
        >
          <strong>{pro.name} · {pro.category}</strong>
          <span class="mv-muted">{pro.description}</span>
        </button>
      {/each}
    </div>
  </section>

  <section class="mv-card" aria-labelledby="grounding-heading">
    <h2 id="grounding-heading">{t('crisis.breathingHeading')}</h2>
    <mv-breathing-pacer pattern="4-7-8" target-cycles={3} locale={i18n.locale}></mv-breathing-pacer>
  </section>

  <footer class="mv-flow-actions">
    <button
      type="button"
      class="mv-btn mv-touch-target"
      onclick={() => appStore.goBackFromCrisis()}
    >
      {t('app.return')}
    </button>
    <span></span>
  </footer>
</section>
