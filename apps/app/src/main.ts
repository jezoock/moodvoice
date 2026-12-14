import '@moodvoice/theme/css';
import { registerDesignSystem } from './lib/ds/register';
import { mount } from 'svelte';
import App from './App.svelte';

registerDesignSystem();

const target = document.getElementById('app');
if (!target) {
  throw new Error('Root #app mount element not found');
}

mount(App, { target });
