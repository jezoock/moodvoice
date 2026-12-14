import { render } from '@stencil/vitest';
import { describe, expect, it, vi } from 'vitest';
import './pattern-timeline';

describe('mv-pattern-timeline', () => {
  it('renders baseline guide, score columns, and emits pointSelect on activation', async () => {
    const { root, waitForChanges } = await render(
      '<mv-pattern-timeline heading="7-Day Trend"></mv-pattern-timeline>',
    );
    const el = root as HTMLElement & { points: unknown[]; baseline: number };
    el.baseline = 6.5;
    el.points = [
      { id: 'c1', label: 'Mon', score: 3, emotion: 'stressed' },
      { id: 'c2', label: 'Tue', score: 8, emotion: 'calm' },
    ];
    await waitForChanges();

    const selected = vi.fn();
    root.addEventListener('pointSelect', (e: Event) => selected((e as CustomEvent<string>).detail));

    expect(root.querySelector('.mv-pattern-timeline__baseline')?.textContent).toContain('6.5/10');
    const cols = root.querySelectorAll<HTMLButtonElement>('.mv-pattern-timeline__col');
    expect(cols.length).toBe(2);
    expect(cols[0].classList.contains('mv-pattern-timeline__col--low')).toBe(true);
    expect(cols[1].classList.contains('mv-pattern-timeline__col--high')).toBe(true);

    cols[1].click();
    expect(selected).toHaveBeenCalledWith('c2');
  });
});
