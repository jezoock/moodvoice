<script lang="ts">
  import { onMount } from 'svelte';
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
  let relationship = $state('Friend');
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
      error = 'Please enter both a name and a phone number.';
      return;
    }
    if (contacts.length >= 5) {
      error = 'You can add up to 5 trusted contacts.';
      return;
    }
    contacts = [
      ...contacts,
      {
        id: crypto.randomUUID(),
        name: trimmedName,
        phone: trimmedPhone,
        relationship: relationship.trim() || 'Trusted Contact',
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
    <ds-badge type="info">Step 4 · Safety Net (Encrypted Separate Key)</ds-badge>
    <h1 id="tc-heading">Set up your Trusted Circle</h1>
    <p class="mv-muted">
      Optional, up to 5 people who care about you. Contacts are encrypted with a dedicated key
      isolated from your check-ins. They are never contacted without an "I'm Okay" prompt first.
    </p>
  </header>

  <form class="mv-form" onsubmit={addContact}>
    <div class="mv-form-row">
      <label class="mv-field">
        <span>Name</span>
        <input type="text" placeholder="Maya" bind:value={name} />
      </label>
      <label class="mv-field">
        <span>Phone number</span>
        <input type="tel" placeholder="+33 6 12 34 56 78" bind:value={phone} />
      </label>
    </div>

    <div class="mv-form-row">
      <label class="mv-field">
        <span>Relationship</span>
        <input type="text" placeholder="Sister, Partner, Friend" bind:value={relationship} />
      </label>
      <label class="mv-field">
        <span>Alert tier</span>
        <select bind:value={tier}>
          <option value="crisis_only">Crisis escalation only</option>
          <option value="elevated_concern">Sustained low readiness</option>
          <option value="all_alerts">All safety check-ins</option>
        </select>
      </label>
    </div>

    <button type="submit" class="mv-btn mv-touch-target" disabled={contacts.length >= 5}>
      Add Contact ({contacts.length}/5)
    </button>
  </form>

  {#if contacts.length > 0}
    <ul class="mv-contact-list" aria-label="Configured trusted contacts">
      {#each contacts as contact (contact.id)}
        <li class="mv-contact-item mv-card">
          <div>
            <strong>{contact.name}</strong>
            <span class="mv-muted"> · {contact.relationship}</span>
            <div class="mv-muted">{contact.phone} · {contact.notificationTier.replaceAll('_', ' ')}</div>
          </div>
          <button
            type="button"
            class="mv-btn mv-touch-target"
            aria-label={`Remove ${contact.name}`}
            onclick={() => removeContact(contact.id)}
          >
            Remove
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
      Skip for Now
    </button>
    <button
      type="button"
      class="mv-btn mv-btn--primary mv-touch-target"
      disabled={contacts.length === 0 || saving}
      onclick={saveAndContinue}
    >
      {saving ? 'Encrypting…' : 'Save Trusted Circle'}
    </button>
  </footer>
</section>
