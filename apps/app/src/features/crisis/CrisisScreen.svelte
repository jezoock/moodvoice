<script lang="ts">
  import { onMount } from 'svelte';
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
  let newRelation = $state('Friend');
  let newTier = $state<TrustedContact['notificationTier']>('crisis_only');
  let confirmNotify = $state(false);
  let alertFeedback = $state<string | null>(null);
  let alertBusy = $state(false);

  async function loadRegional(code: string) {
    const [h, pro] = await Promise.all([
      getCrisisHotlines(code),
      getProfessionalResources(code),
    ]);
    hotlines = h;
    proResources = pro;
  }

  function cleanPhone(phone: string): string {
    return phone.replaceAll(/\s+/g, '');
  }

  onMount(async () => {
    await loadRegional(country);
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
        relationship: newRelation.trim() || 'Trusted contact',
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
      const res = await notifyTrustedCircle(
        "I'm going through a difficult moment and wanted to reach out to my Trusted Circle.",
        'high',
        true,
      );
      confirmNotify = false;
      alertFeedback = res.fallbackManualSms
        ? 'Offline or cloud alert unavailable — use the one-tap Call or Send SMS buttons below immediately.'
        : `Alert dispatched to ${res.sentCount} Trusted Circle contact(s) (${res.deliveredChannels.join(', ')}) and logged to your 90-day audit trail.`;
    } catch (err) {
      alertFeedback = err instanceof Error ? err.message : String(err);
    } finally {
      alertBusy = false;
    }
  }
</script>

<section class="mv-flow-card mv-surface" aria-labelledby="crisis-heading">
  <header class="mv-flow-header">
    <ds-badge type="error">Immediate Support · Always Available Offline</ds-badge>
    <h1 id="crisis-heading">You don't have to face this alone</h1>
    <p class="mv-muted">
      If you are in immediate danger or having thoughts of harming yourself, reach out right now.
      All hotline numbers and your Trusted Circle are cached locally and connect in one tap.
    </p>
  </header>

  <div class="mv-controls" role="group" aria-label="Filter resources by region">
    {#each ['FR', 'US', 'UK', 'ALL'] as code}
      <button
        type="button"
        class="mv-btn mv-touch-target"
        class:mv-btn--active={country === code}
        onclick={() => {
          country = code as typeof country;
          loadRegional(code);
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
      <h2 id="trusted-circle-heading">Your Trusted Circle ({contacts.length}/5)</h2>
      <div class="mv-controls">
        <ds-badge type="info">Local AES-256-GCM</ds-badge>
        {#if contacts.length < 5}
          <button
            type="button"
            class="mv-btn"
            onclick={() => (showAddContact = !showAddContact)}
          >
            {showAddContact ? 'Cancel' : 'Add Contact'}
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
            <span>Name</span>
            <input type="text" required bind:value={newName} placeholder="Maya" />
          </label>
          <label class="mv-field">
            <span>Phone</span>
            <input type="tel" required bind:value={newPhone} placeholder="+33 6 12 34 56 78" />
          </label>
        </div>
        <div class="mv-form-row">
          <label class="mv-field">
            <span>Relationship</span>
            <input type="text" bind:value={newRelation} placeholder="Sister / Partner" />
          </label>
          <label class="mv-field">
            <span>Alert Tier</span>
            <select bind:value={newTier}>
              <option value="crisis_only">Crisis Only</option>
              <option value="elevated_concern">Elevated Concern</option>
              <option value="all_alerts">All Safety Alerts</option>
            </select>
          </label>
        </div>
        <button type="submit" class="mv-btn mv-btn--primary mv-touch-target">
          Save Encrypted Contact
        </button>
      </form>
    {/if}

    {#if contacts.length === 0}
      <p class="mv-muted">
        No emergency contacts saved yet. Add someone you trust for one-tap call, SMS, or crisis
        alerts.
      </p>
    {:else}
      {#if appStore.isOffline}
        <p class="mv-muted">
          Offline mode: call or text your contacts directly below. Automatic server notifications
          resume once connectivity returns.
        </p>
      {/if}

      {#if !confirmNotify}
        <button
          type="button"
          class="mv-btn mv-btn--primary mv-touch-target"
          onclick={() => (confirmNotify = true)}
        >
          Send Crisis Alert to Trusted Circle ({contacts.length})
        </button>
      {:else}
        <div class="mv-hotline-btn">
          <strong>Confirm sending a support alert to your Trusted Circle?</strong>
          <span class="mv-muted">
            MoodVoice will notify your eligible contacts and record an entry in your 90-day crisis
            audit log.
          </span>
          <div class="mv-button-row">
            <button
              type="button"
              class="mv-btn mv-btn--primary mv-touch-target"
              disabled={alertBusy}
              onclick={dispatchTrustedCircleAlert}
            >
              {alertBusy ? 'Sending…' : 'Confirm & Notify Now'}
            </button>
            <button
              type="button"
              class="mv-btn mv-touch-target"
              onclick={() => (confirmNotify = false)}
            >
              Cancel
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
                Remove
              </button>
            </div>
            <span class="mv-muted">{c.phone} · Tier: {c.notificationTier.replaceAll('_', ' ')}</span>
            <div class="mv-button-row">
              <button
                type="button"
                class="mv-btn mv-btn--primary mv-touch-target"
                onclick={() => openExternalUri(`tel:${cleanPhone(c.phone)}`)}
              >
                Call {c.name}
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
                Send SMS
              </button>
            </div>
          </div>
        {/each}
      </div>
    {/if}
  </section>

  <section class="mv-card" aria-labelledby="pro-resources-heading">
    <h2 id="pro-resources-heading">Professional Care &amp; Therapy Handoff</h2>
    <p class="mv-muted">
      MoodVoice is a wellness companion, not clinical therapy. Connect with licensed professionals:
    </p>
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
    <h2 id="grounding-heading">Slow Your Breath Right Now</h2>
    <mv-breathing-pacer pattern="4-7-8" target-cycles={3}></mv-breathing-pacer>
  </section>

  <footer class="mv-flow-actions">
    <button
      type="button"
      class="mv-btn mv-touch-target"
      onclick={() => appStore.goBackFromCrisis()}
    >
      Return
    </button>
    <span></span>
  </footer>
</section>
