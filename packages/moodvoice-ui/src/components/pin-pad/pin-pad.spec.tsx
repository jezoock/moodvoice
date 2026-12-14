import { render } from '@stencil/vitest';
import { describe, expect, it, vi } from 'vitest';
import './pin-pad';

describe('mv-pin-pad', () => {
  it('enters digits, updates dot indicators, and emits pinComplete at configured length', async () => {
    const { root, waitForChanges } = await render('<mv-pin-pad length="4"></mv-pin-pad>');
    await waitForChanges();

    const onComplete = vi.fn();
    root.addEventListener('pinComplete', (e: Event) => onComplete((e as CustomEvent<string>).detail));

    for (const digit of ['2', '4', '6', '8']) {
      const btn = root.querySelector<HTMLButtonElement>(`button[aria-label="Digit ${digit}"]`);
      expect(btn).toBeTruthy();
      btn!.click();
      await waitForChanges();
    }

    expect(root.querySelectorAll('.mv-pin-pad__dot--filled').length).toBe(4);
    expect(onComplete).toHaveBeenCalledWith('2468');
  });

  it('supports backspace deletion and error alert rendering', async () => {
    const { root, waitForChanges } = await render(
      '<mv-pin-pad length="6" error="Incorrect PIN"></mv-pin-pad>',
    );
    await waitForChanges();

    expect(root.querySelector('[role="alert"]')?.textContent).toBe('Incorrect PIN');
    root.querySelector<HTMLButtonElement>('button[aria-label="Digit 1"]')!.click();
    root.querySelector<HTMLButtonElement>('button[aria-label="Digit 2"]')!.click();
    await waitForChanges();
    expect(root.querySelectorAll('.mv-pin-pad__dot--filled').length).toBe(2);

    root.querySelector<HTMLButtonElement>('button[aria-label="Delete last digit"]')!.click();
    await waitForChanges();
    expect(root.querySelectorAll('.mv-pin-pad__dot--filled').length).toBe(1);
  });
});
