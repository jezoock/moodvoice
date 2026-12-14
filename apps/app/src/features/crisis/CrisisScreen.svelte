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
      All options below connect in one tap.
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
      <h2>Your Trusted Circle</h2>
      <div class="mv-hotline-list">
        {#each contacts as c (c.id)}
          <button
            type="button"
            class="mv-hotline-btn mv-touch-target"
            onclick={() => openExternalUri(`tel:${c.phone.replaceAll(/\s+/g, '')}`)}
          >
            <strong>Call {c.name} ({c.relationship})</strong>
            <span class="mv-muted">{c.phone}</span>
          </button>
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
