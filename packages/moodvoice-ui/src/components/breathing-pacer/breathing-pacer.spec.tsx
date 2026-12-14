import { render } from '@stencil/vitest';
import { describe, expect, it, vi } from 'vitest';
import './breathing-pacer';

describe('mv-breathing-pacer', () => {
  it('renders ready state, allows switching pattern, and emits breathingPhase on start', async () => {
    const { root, waitForChanges } = await render(
      '<mv-breathing-pacer pattern="calm" target-cycles="2"></mv-breathing-pacer>',
    );
    await waitForChanges();

    const phases: Array<{ phase: string; seconds: number }> = [];
    root.addEventListener('breathingPhase', (e: Event) => {
      phases.push((e as CustomEvent<{ phase: string; seconds: number }>).detail);
    });

    const boxBtn = Array.from(root.querySelectorAll<HTMLButtonElement>('.mv-breathing-pacer__chip')).find(
      b => b.textContent?.includes('Box'),
    )!;
    boxBtn.click();
    await waitForChanges();
    expect(boxBtn.getAttribute('aria-pressed')).toBe('true');

    const startBtn = root.querySelector<HTMLButtonElement>('.mv-breathing-pacer__btn--primary')!;
    startBtn.click();
    await waitForChanges();

    expect(phases.length).toBeGreaterThanOrEqual(1);
    expect(phases[0].phase).toBe('inhale');
    expect(root.querySelector('.mv-breathing-pacer__cue')?.textContent).toBe('Breathe in');

    // Pause cleanly so interval is cleared in test runner
    const stopBtn = root.querySelector<HTMLButtonElement>('.mv-breathing-pacer__btn')!;
    stopBtn.click();
    await waitForChanges();
    expect(root.querySelector('.mv-breathing-pacer__cue')?.textContent).toBe('Ready to breathe');
  });
});
