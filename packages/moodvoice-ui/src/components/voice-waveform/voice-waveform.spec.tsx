import { render } from '@stencil/vitest';
import { describe, expect, it } from 'vitest';
import './voice-waveform';

describe('mv-voice-waveform', () => {
  it('renders requested bar count and switches state class on active/processing', async () => {
    const { root, waitForChanges } = await render(
      '<mv-voice-waveform bars="16" active></mv-voice-waveform>',
    );
    await waitForChanges();

    expect(root.classList.contains('mv-voice-waveform--active')).toBe(true);
    expect(root.querySelectorAll('.mv-voice-waveform__bar').length).toBe(16);
    expect(root.querySelector('[role="img"]')?.getAttribute('aria-label')).toBe(
      'Listening to your voice',
    );
  });
});
