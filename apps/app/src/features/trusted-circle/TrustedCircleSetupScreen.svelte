<script lang="ts">
  import { onMount } from 'svelte';
  import { t } from '../../lib/i18n/index.svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    getTrustedContacts,
    saveTrustedContacts,
    skipTrustedCircle,
    type TrustedContact,
  } from '../../lib/tauri/client';

  let contacts = $state<TrustedContact[]>([]);
  let name = $state('');
  let phone = $state('');
  let relationship = $state(t('tc.defaultRelation'));
  let tier = $state<TrustedContact['notificationTier']>('crisis_only');
  let error = $state('');
  let saving = $state(false);

  onMount(async () => {
    try {
      contacts = await getTrustedContacts();
    } catch {
      contacts = [];
    }
  });

  function addContact(event: Event) {
    event.preventDefault();
    error = '';
    const trimmedName = name.trim();
    const trimmedPhone = phone.trim();
    if (!trimmedName || !trimmedPhone) {
      error = t('tc.errorRequired');
      return;
    }
    if (contacts.length >= 5) {
      error = t('tc.errorMax');
      return;
    }
    contacts = [
      ...contacts,
      {
        id: crypto.randomUUID(),
        name: trimmedName,
        phone: trimmedPhone,
        relationship: relationship.trim() || t('tc.defaultRelation'),
        notificationTier: tier,
      },
    ];
    name = '';
    phone = '';
  }

  function removeContact(id: string) {
    contacts = contacts.filter(c => c.id !== id);
  }

  async function saveAndContinue() {
    saving = true;
    error = '';
    try {
      const next = await saveTrustedContacts(contacts);
      appStore.applyBootState(next, '/onboarding/disclaimers');
    } catch (err) {
      error = err instanceof Error ? err.message : String(err);
    } finally {
      saving = false;
    }
  }

  async function skip() {
    saving = true;
    try {
      const next = await skipTrustedCircle();
      appStore.applyBootState(next, '/onboarding/disclaimers');
    } finally {
      saving = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="tc-heading">
  <header class="mv-flow-header">
    <ds-badge type="info">{t('tc.badge')}</ds-badge>
    <h1 id="tc-heading">{t('tc.title')}</h1>
    <p class="mv-muted">{t('tc.desc')}</p>
  </header>

  <form class="mv-form" onsubmit={addContact}>
    <div class="mv-form-row">
      <label class="mv-field">
        <span>{t('tc.name')}</span>
        <input type="text" placeholder="Maya" bind:value={name} />
      </label>
      <label class="mv-field">
        <span>{t('tc.phone')}</span>
        <input type="tel" placeholder="+33 6 12 34 56 78" bind:value={phone} />
      </label>
    </div>

    <div class="mv-form-row">
      <label class="mv-field">
        <span>{t('tc.relationship')}</span>
        <input type="text" placeholder={t('tc.relationshipPlaceholder')} bind:value={relationship} />
      </label>
      <label class="mv-field">
        <span>{t('tc.alertTier')}</span>
        <select bind:value={tier}>
          <option value="crisis_only">{t('tc.tier.crisis_only')}</option>
          <option value="elevated_concern">{t('tc.tier.elevated_concern')}</option>
          <option value="all_alerts">{t('tc.tier.all_alerts')}</option>
        </select>
      </label>
    </div>

    <button type="submit" class="mv-btn mv-touch-target" disabled={contacts.length >= 5}>
      {t('tc.addContact', { count: contacts.length })}
    </button>
  </form>

  {#if contacts.length > 0}
    <ul class="mv-contact-list" aria-label={t('tc.listAria')}>
      {#each contacts as contact (contact.id)}
        <li class="mv-contact-item mv-card">
          <div>
            <strong>{contact.name}</strong>
            <span class="mv-muted"> · {contact.relationship}</span>
            <div class="mv-muted">
              {contact.phone} · {t(`tc.tier.${contact.notificationTier}`)}
            </div>
          </div>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            aria-label={t('tc.removeAria', { name: contact.name })}
            onclick={() => removeContact(contact.id)}
          >
            {t('app.remove')}
          </button>
        </li>
      {/each}
    </ul>
  {/if}

  {#if error}
    <ds-alert type="error" live>{error}</ds-alert>
  {/if}

  <footer class="mv-flow-actions">
    <button type="button" class="mv-btn mv-touch-target" disabled={saving} onclick={skip}>
      {t('tc.skip')}
    </button>
    <button
      type="button"
      class="mv-btn mv-btn--primary mv-touch-target"
      disabled={contacts.length === 0 || saving}
      onclick={saveAndContinue}
    >
      {saving ? t('tc.saving') : t('tc.save')}
    </button>
  </footer>
</section>
