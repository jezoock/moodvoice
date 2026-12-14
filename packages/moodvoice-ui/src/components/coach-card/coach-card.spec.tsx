import { render } from '@stencil/vitest';
import { describe, expect, it } from 'vitest';
import './coach-card';

describe('mv-coach-card', () => {
  it('renders adaptive tone class, Quiet Coach message, and secondary emotion chips', async () => {
    const { root, waitForChanges } = await render(
      '<mv-coach-card emotion="anxious" tone="neutral" processing-type="edge" secondary="tired, stressed" message="I&#39;m hearing anxious energy."></mv-coach-card>',
    );
    await waitForChanges();

    expect(root.classList.contains('mv-coach-card--neutral')).toBe(true);
    expect(root.querySelector('.mv-coach-card__emotion')?.textContent).toBe('anxious');
    expect(root.querySelector('.mv-coach-card__meta')?.textContent).toContain('On-device');
    const chips = Array.from(root.querySelectorAll('.mv-coach-card__chip')).map(el =>
      el.textContent?.trim(),
    );
    expect(chips).toEqual(['tired', 'stressed']);
  });
});
