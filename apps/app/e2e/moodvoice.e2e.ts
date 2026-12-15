import { expect, test, type Page } from '@playwright/test';

async function enterPin(page: Page, digits: string) {
  for (const digit of digits) {
    await page.locator('mv-pin-pad button', { hasText: new RegExp(`^${digit}$`) }).click();
  }
}

async function completeOnboardingFunnel(page: Page) {
  // Step 1: Create & confirm 6-digit PIN
  await expect(page.getByRole('heading', { name: /Protect your emotional data/i })).toBeVisible();
  await enterPin(page, '135790');
  await expect(page.locator('mv-pin-pad .mv-pin-pad__label')).toContainText('Confirm');
  await enterPin(page, '135790');

  // Step 2: 3-slide Onboarding explanation
  await expect(page.getByRole('heading', { name: /Speak naturally/i })).toBeVisible();
  await page.getByRole('button', { name: 'Continue' }).click();
  await expect(page.getByRole('heading', { name: /How voice analysis actually works/i })).toBeVisible();
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.getByRole('button', { name: /Review Biometric Consent/i }).click();

  // Step 3: BIPA Biometric Consent + UTC Receipt Summary
  await expect(page.getByRole('heading', { name: /Choose how your voice is processed/i })).toBeVisible();
  const grantBtn = page.getByRole('button', { name: /Grant Consent & Review Summary/i });
  await expect(grantBtn).toBeDisabled();
  await page.getByRole('checkbox').check();
  await expect(grantBtn).toBeEnabled();
  await grantBtn.click();
  await expect(page.getByRole('heading', { name: /Biometric consent recorded/i })).toBeVisible();
  await expect(page.getByText(/Timestamp \(UTC\):/i)).toBeVisible();
  await page.getByRole('button', { name: 'Continue' }).click();

  // Step 4: Research Consent (guilt-free opt-out)
  await expect(page.getByRole('heading', { name: /Help improve emotional recognition/i })).toBeVisible();
  await page.getByRole('button', { name: /No Thanks, Keep Private/i }).click();

  // Step 5: Trusted Circle contact setup
  await expect(page.getByRole('heading', { name: /Set up your Trusted Circle/i })).toBeVisible();
  await page.getByPlaceholder('Maya').fill('Maya');
  await page.getByPlaceholder('+33 6 12 34 56 78').fill('+33 6 12 34 56 78');
  await page.getByRole('button', { name: /Add Contact/i }).click();
  await expect(page.getByText('Maya')).toBeVisible();
  await page.getByRole('button', { name: /Save Trusted Circle/i }).click();

  // Step 6: Wellness Disclaimers
  await expect(page.getByRole('heading', { name: /What MoodVoice is/i })).toBeVisible();
  await page.getByRole('checkbox').check();
  await page.getByRole('button', { name: /Start First Check-In/i }).click();

  // Step 7: Guided First Voice Check-In via <mv-voice-orb>
  await expect(page.getByRole('heading', { name: /Talk naturally about how you feel/i })).toBeVisible();
  const orbBtn = page.locator('mv-voice-orb .mv-voice-orb__button');
  await orbBtn.click();
  await expect(page.getByRole('button', { name: /Cancel & Discard/i })).toBeVisible();
  // Stop recording to trigger analysis
  await orbBtn.click();
  await expect(page.getByRole('heading', { name: /Here's what I heard/i })).toBeVisible();
  await page.getByRole('button', { name: 'Confirm Read' }).click();
  await expect(page.getByRole('button', { name: /Saved/i })).toBeVisible();
  await page.getByRole('button', { name: 'Go to Dashboard' }).click();

  // Arrived at live Home Dashboard
  await expect(page.getByRole('heading', { name: 'Quiet Coach' })).toBeVisible();
  await expect(page.locator('mv-readiness-ring')).toBeVisible();
  await expect(page.locator('mv-coach-card')).toBeVisible();
}

test.describe('MoodVoice Cross-Device E2E (Epics 1–7)', () => {
  test('allows unconditional 1-tap Crisis Support before PIN setup and enforces clinical tone (FR22)', async ({
    page,
  }) => {
    const errors: string[] = [];
    page.on('pageerror', err => errors.push(err.message));

    await page.goto('/');
    await expect(page.getByRole('heading', { name: /Protect your emotional data/i })).toBeVisible();

    // 1-tap Crisis Dock works without authentication
    await page.locator('mv-crisis-dock button').click();
    await expect(page.getByRole('heading', { name: /You don't have to face this alone/i })).toBeVisible();
    await expect(page.locator('html')).toHaveAttribute('data-tone', 'clinical');
    await expect(page.getByText(/3114/)).toBeVisible();

    // Switch region to US -> 988 hotline shown
    await page.getByRole('button', { name: 'US', exact: true }).click();
    await expect(page.getByText(/988 Suicide & Crisis Lifeline/)).toBeVisible();

    // Return back to PIN setup cleanly
    await page.getByRole('button', { name: 'Return' }).click();
    await expect(page.getByRole('heading', { name: /Protect your emotional data/i })).toBeVisible();
    expect(errors).toEqual([]);
  });

  test('completes full Epics 1–7 journey: onboarding, themes/tones, insights/breathing, notifications/widgets, crisis, and GDPR delete', async ({
    page,
  }) => {
    const errors: string[] = [];
    page.on('pageerror', err => errors.push(err.message));

    await page.goto('/');
    await completeOnboardingFunnel(page);

    // Theme switching: Dark -> Light Neuromorphic & Adaptive Tones
    await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark');
    await page.getByRole('button', { name: /Toggle dark or light theme/i }).click();
    await expect(page.locator('html')).toHaveAttribute('data-theme', 'light');
    await page.getByLabel('Adaptive tone preview').selectOption('neutral');
    await expect(page.locator('html')).toHaveAttribute('data-tone', 'neutral');

    // Connectivity / Offline graceful degradation disclosure drawer (Story 7.5)
    await page.locator('.mv-status-pill').click();
    await expect(page.getByText(/Voice check-ins:/i)).toBeVisible();
    await page.getByRole('button', { name: 'Close' }).click();

    // Epic 3: Insights, <mv-pattern-timeline>, Playlists & <mv-breathing-pacer>
    await page.getByRole('navigation', { name: 'Primary navigation' }).getByRole('button', { name: 'Insights' }).click();
    await expect(page.getByRole('heading', { name: /Patterns, Insights & Guidance/i })).toBeVisible();
    await expect(page.locator('mv-pattern-timeline')).toBeVisible();
    await expect(page.locator('mv-breathing-pacer')).toBeVisible();
    await page.locator('mv-breathing-pacer .mv-breathing-pacer__btn--primary').click();
    await expect(page.locator('mv-breathing-pacer .mv-breathing-pacer__cue')).toHaveText('Breathe in');
    await page.locator('mv-breathing-pacer .mv-breathing-pacer__btn').click();

    // Epic 6: Notifications, Quiet Hours / DND / Crisis Override Simulator & Privacy-Safe Widget Preview
    await page.getByRole('navigation', { name: 'Primary navigation' }).getByRole('button', { name: 'Alerts' }).click();
    await expect(page.getByRole('heading', { name: /Notifications, Quiet Hours & Widgets/i })).toBeVisible();

    // Enable Morning Reminder -> simulate during 23:15 Quiet Hours + DND -> Held!
    await page.getByLabel(/Morning Readiness Reminder/i).check();
    await page.getByRole('button', { name: 'Evaluate Policy' }).click();
    await expect(page.getByText(/Held/i).first()).toBeVisible();

    // Switch simulator to Crisis Check-In -> bypasses Quiet Hours & DND (Story 6.6)!
    await page.getByRole('combobox', { name: 'Notification Type' }).selectOption('crisis_check_in');
    await page.getByRole('button', { name: 'Evaluate Policy' }).click();
    await expect(page.getByText(/Crisis Override Active/i)).toBeVisible();
    await page.getByRole('button', { name: 'Send Test OS Notification' }).click();
    await expect(page.getByText(/OS notification dispatched/i)).toBeVisible();

    // Verify Privacy-Safe Widget Preview shows Readiness Score without emotion labels (Stories 6.7–6.8)
    const widgetCard = page.locator('.mv-widget-card--small');
    await expect(widgetCard).toContainText('7/10');
    await expect(widgetCard).not.toContainText(/calm|anxious|stressed|sad/i);

    // Epic 4: Safety Net Hub — Trusted Circle 1-tap Call/SMS & Professional Care Handoff
    await page.getByRole('navigation', { name: 'Primary navigation' }).getByRole('button', { name: 'Support' }).click();
    await expect(page.getByRole('heading', { name: /Your Trusted Circle \(1\/5\)/i })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Call Maya' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Send SMS' })).toBeVisible();
    await expect(page.getByRole('heading', { name: /Professional Care & Therapy Handoff/i })).toBeVisible();

    // Epic 5: Privacy & Data Ownership Dashboard — Export + Full GDPR/BIPA Erasure
    await page.getByRole('button', { name: 'Return' }).click();
    await page.getByRole('navigation', { name: 'Primary navigation' }).getByRole('button', { name: 'Privacy' }).click();
    await expect(page.getByRole('heading', { name: /Data Ownership, Privacy & Sync/i })).toBeVisible();
    await page.getByRole('button', { name: 'Export CSV' }).click();
    await expect(page.getByText(/Exported moodvoice-export-.*\.csv/i)).toBeVisible();

    // Full local + cloud wipe returns user cleanly to fresh setup (Story 5.3)
    await page.getByRole('button', { name: /Request Full Data Deletion/i }).click();
    await page.getByPlaceholder('DELETE').fill('DELETE');
    await page.getByRole('button', { name: /Permanently Delete Everything/i }).click();
    await expect(page.getByRole('heading', { name: /Protect your emotional data/i })).toBeVisible();

    expect(errors).toEqual([]);
  });

  test('renders cleanly with prefers-reduced-motion enabled and valid WCAG touch targets', async ({
    page,
  }) => {
    await page.emulateMedia({ reducedMotion: 'reduce' });
    await page.goto('/');

    const crisisBtn = page.locator('mv-crisis-dock button');
    await expect(crisisBtn).toBeVisible();
    const box = await crisisBtn.boundingBox();
    expect(box).not.toBeNull();
    // WCAG 2.1 AA touch target >= 44px
    expect(box!.height).toBeGreaterThanOrEqual(44);
    expect(box!.width).toBeGreaterThanOrEqual(44);
  });

  test('switches live between English and French across Svelte screens and Stencil components', async ({
    page,
  }) => {
    await page.goto('/');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page.getByRole('heading', { name: /Protect your emotional data/i })).toBeVisible();
    await expect(page.locator('mv-pin-pad button', { hasText: 'Clear' })).toBeVisible();

    // Switch to French via topbar FR toggle
    await page.getByRole('button', { name: /Switch language/i }).click();
    await expect(page.locator('html')).toHaveAttribute('lang', 'fr');
    await expect(page.getByRole('heading', { name: /Protégez vos données émotionnelles/i })).toBeVisible();
    await expect(page.locator('mv-pin-pad button', { hasText: 'Effacer' })).toBeVisible();

    // Verify crisis screen + Stencil breathing pacer + backend-localized pro resources render in French
    await page.locator('mv-crisis-dock button').click();
    await expect(page.getByRole('heading', { name: /Vous n’avez pas à affronter cela seul/i })).toBeVisible();
    await expect(page.getByText(/Psychologues remboursés/i)).toBeVisible();
    await expect(page.locator('mv-breathing-pacer .mv-breathing-pacer__btn--primary')).toHaveText(
      'Démarrer la respiration guidée',
    );

    // Switch back to English cleanly and verify pro resources switch back to English
    await page.getByRole('button', { name: /Changer la langue/i }).click();
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page.getByRole('heading', { name: /You don't have to face this alone/i })).toBeVisible();
    await expect(page.getByText(/Reimbursed Therapy/i)).toBeVisible();
  });
});
