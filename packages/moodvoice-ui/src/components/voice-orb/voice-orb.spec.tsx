import { render } from '@stencil/vitest';
import { describe, expect, it, vi } from 'vitest';
import './voice-orb';

describe('mv-voice-orb', () => {
  it('renders idle state and emits orbToggle when activated', async () => {
    const { root, waitForChanges } = await render('<mv-voice-orb state="idle"></mv-voice-orb>');
    await waitForChanges();

    const onToggle = vi.fn();
    root.addEventListener('orbToggle', (e: Event) => onToggle((e as CustomEvent<string>).detail));

    const btn = root.querySelector<HTMLButtonElement>('.mv-voice-orb__button')!;
    expect(btn.getAttribute('aria-label')).toBe('Start voice check-in');
    btn.click();
    expect(onToggle).toHaveBeenCalledWith('idle');
  });

  it('disables trigger and announces busy state during processing', async () => {
    const { root, waitForChanges } = await render(
      '<mv-voice-orb state="processing"></mv-voice-orb>',
    );
    await waitForChanges();

    const onToggle = vi.fn();
    root.addEventListener('orbToggle', () => onToggle());

    const btn = root.querySelector<HTMLButtonElement>('.mv-voice-orb__button')!;
    expect(btn.hasAttribute('disabled')).toBe(true);
    expect(btn.getAttribute('aria-busy')).toBe('true');
    btn.click();
    expect(onToggle).not.toHaveBeenCalled();
  });
});
