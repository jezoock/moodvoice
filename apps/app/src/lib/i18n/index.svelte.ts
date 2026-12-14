import type { Emotion, ToneLevel } from '../tauri/client';
import { en, fr, type Locale, type TranslationKey } from './translations';

export type { Locale, TranslationKey };

const STORAGE_KEY = 'mv.locale';
const DICTIONARIES: Record<Locale, Record<TranslationKey, string>> = { en, fr };

export function detectInitialLocale(): Locale {
  if (typeof window !== 'undefined') {
    try {
      const saved = window.localStorage.getItem(STORAGE_KEY);
      if (saved === 'fr' || saved === 'en') return saved;
    } catch {
      // Ignore storage failures in restricted contexts
    }
  }
  if (typeof navigator !== 'undefined' && navigator.language?.toLowerCase().startsWith('fr')) {
    return 'fr';
  }
  return 'en';
}

export function translate(
  locale: Locale,
  key: TranslationKey,
  vars?: Record<string, string | number>,
): string {
  const dict = DICTIONARIES[locale] ?? en;
  const raw = dict[key] ?? en[key] ?? key;
  if (!vars) return raw;
  return raw.replaceAll(/\{(\w+)\}/g, (_match, name: string) =>
    name in vars ? String(vars[name]) : `{${name}}`,
  );
}

class I18nStore {
  locale = $state<Locale>(detectInitialLocale());

  setLocale(next: Locale): void {
    this.locale = next;
    if (typeof document !== 'undefined') {
      document.documentElement.lang = next;
    }
    if (typeof window !== 'undefined') {
      try {
        window.localStorage.setItem(STORAGE_KEY, next);
      } catch {
        // Ignore storage failures
      }
    }
  }

  toggleLocale(): void {
    this.setLocale(this.locale === 'fr' ? 'en' : 'fr');
  }
}

export const i18n = new I18nStore();

export function t(key: TranslationKey, vars?: Record<string, string | number>): string {
  return translate(i18n.locale, key, vars);
}

export function emotionLabel(emotion: Emotion | string): string {
  const key = `emotion.${emotion}` as TranslationKey;
  if (key in en) {
    return t(key);
  }
  return emotion;
}

export function toneLabel(tone: ToneLevel | 'auto'): string {
  const key = `tone.${tone}` as TranslationKey;
  return t(key);
}

export function intensityLabel(intensity: string): string {
  const key = `intensity.${intensity}` as TranslationKey;
  if (key in en) {
    return t(key);
  }
  return intensity;
}
