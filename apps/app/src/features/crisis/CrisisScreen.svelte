<script lang="ts">
  import { onMount } from 'svelte';
  import { appStore } from '../../lib/stores/app.svelte';
  import {
    getCrisisHotlines,
    getTrustedContacts,
    openExternalUri,
    type CrisisHotline,
    type TrustedContact,
  } from '../../lib/tauri/client';

  let country = $state<'FR' | 'US' | 'UK' | 'ALL'>('FR');
  let hotlines = $state<CrisisHotline[]>([]);
  let contacts = $state<TrustedContact[]>([]);

  async function loadHotlines(code: string) {
    hotlines = await getCrisisHotlines(code);
  }

  function cleanPhone(phone: string): string {
    return phone.replaceAll(/\s+/g, '');
  }

  onMount(async () => {
    await loadHotlines(country);
    try {
      contacts = await getTrustedContacts();
    } catch {
      contacts = [];
    }
  });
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

  <div class="mv-controls" role="group" aria-label="Filter hotlines by region">
    {#each ['FR', 'US', 'UK', 'ALL'] as code}
      <button
        type="button"
        class="mv-btn mv-touch-target"
        class:mv-btn--active={country === code}
        onclick={() => {
          country = code as typeof country;
          loadHotlines(code);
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

  {#if contacts.length > 0}
    <div class="mv-card">
      <div class="mv-section-header">
        <h2>Your Trusted Circle</h2>
        <ds-badge type="info">Local AES-256-GCM</ds-badge>
      </div>
      {#if appStore.isOffline}
        <p class="mv-muted">
          Offline mode: you can call or text your contacts directly below. Automatic server
          notifications resume once connectivity returns.
        </p>
      {/if}
      <div class="mv-hotline-list">
        {#each contacts as c (c.id)}
          <div class="mv-hotline-btn">
            <strong>{c.name} ({c.relationship})</strong>
            <span class="mv-muted">{c.phone}</span>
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
    </div>
  {/if}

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
