import { render } from '@stencil/vitest';
import { describe, expect, it, vi } from 'vitest';
import './crisis-dock';

describe('mv-crisis-dock', () => {
  it('renders accessible 1-tap emergency trigger and emits crisisOpen', async () => {
    const { root, waitForChanges } = await render('<mv-crisis-dock elevated></mv-crisis-dock>');
    await waitForChanges();

    const onOpen = vi.fn();
    root.addEventListener('crisisOpen', () => onOpen());

    expect(root.classList.contains('mv-crisis-dock--elevated')).toBe(true);
    const btn = root.querySelector<HTMLButtonElement>('.mv-crisis-dock__button')!;
    expect(btn.getAttribute('aria-label')).toBe('Emergency resources, always available');
    btn.click();
    expect(onOpen).toHaveBeenCalledTimes(1);
  });
});
