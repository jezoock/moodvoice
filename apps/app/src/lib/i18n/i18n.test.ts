import { describe, expect, it } from 'vitest';
import { translate } from './index.svelte';
import { en, fr, type TranslationKey } from './translations';

describe('MoodVoice FR/EN i18n', () => {
  it('maintains 100% key parity and non-empty strings between EN and FR dictionaries', () => {
    const enKeys = Object.keys(en).sort();
    const frKeys = Object.keys(fr).sort();
    expect(frKeys).toEqual(enKeys);

    for (const key of enKeys as TranslationKey[]) {
      expect(en[key].trim().length, `EN key ${key}`).toBeGreaterThan(0);
      expect(fr[key].trim().length, `FR key ${key}`).toBeGreaterThan(0);
    }
  });

  it('interpolates template variables cleanly in both locales', () => {
    expect(translate('en', 'tc.addContact', { count: 2 })).toBe('Add Contact (2/5)');
    expect(translate('fr', 'tc.addContact', { count: 2 })).toBe('Ajouter un contact (2/5)');
    expect(translate('fr', 'checkin.confidence', { pct: 84 })).toBe('Confiance : 84%');
  });
});
