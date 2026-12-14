import { render } from '@stencil/vitest';
import { describe, expect, it } from 'vitest';
import './readiness-ring';

describe('mv-readiness-ring', () => {
  it('renders readiness score, tier class, baseline comparison, and WCAG aria-label', async () => {
    const { root, waitForChanges } = await render(
      '<mv-readiness-ring score="8" baseline="6.2"></mv-readiness-ring>',
    );
    await waitForChanges();

    expect(root.classList.contains('mv-readiness-ring--high')).toBe(true);
    expect(root.querySelector('.mv-readiness-ring__value')?.textContent).toBe('8');
    expect(root.querySelector('.mv-readiness-ring__baseline')?.textContent).toBe(
      'Higher than your usual 6.2',
    );
    const frame = root.querySelector('.mv-readiness-ring__frame');
    expect(frame?.getAttribute('role')).toBe('img');
    expect(frame?.getAttribute('aria-label')).toContain('Readiness Score: 8 out of 10');
  });

  it('renders empty state cleanly before first check-in', async () => {
    const { root, waitForChanges } = await render('<mv-readiness-ring></mv-readiness-ring>');
    await waitForChanges();

    expect(root.classList.contains('mv-readiness-ring--empty')).toBe(true);
    expect(root.querySelector('.mv-readiness-ring__value')?.textContent).toBe('--');
  });
});
