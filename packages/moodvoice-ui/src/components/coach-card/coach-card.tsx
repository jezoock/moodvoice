import { Component, Host, Prop, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

export type ToneLevel = 'standard' | 'neutral' | 'clinical';

/**
 * Light-DOM "Quiet Coach" adaptive response card.
 * Adjusts semantic visual cue and aria emphasis to Standard / Neutral / Clinical tone.
 */
@Component({
  tag: 'mv-coach-card',
  styleUrl: 'coach-card.scss',
  shadow: false,
})
export class MvCoachCard {
  /** Primary detected emotion label (e.g. 'calm', 'anxious'). */
  @Prop() emotion = '';

  /** Adaptive tone level matching readiness / crisis state. */
  @Prop() tone: ToneLevel = 'standard';

  /** Coach reflection message ("I'm hearing..."). */
  @Prop() message = '';

  /** Processing mode badge ('edge' or 'cloud'). */
  @Prop() processingType: 'edge' | 'cloud' = 'edge';

  /** Optional comma-separated secondary emotions. */
  @Prop() secondary = '';

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  render() {
    const copy = UI_STRINGS[resolveLocale(this.locale)].coachCard;
    const secondaryList = this.secondary
      ? this.secondary
          .split(',')
          .map(s => s.trim())
          .filter(Boolean)
      : [];

    return (
      <Host class={`mv-coach-card mv-coach-card--${this.tone}`}>
        <article class="mv-coach-card__body" aria-live="polite">
          <header class="mv-coach-card__header">
            <span class="mv-coach-card__emotion">{this.emotion || copy.listening}</span>
            <span class="mv-coach-card__meta">
              {this.processingType === 'edge' ? copy.edge : copy.cloud} ·{' '}
              {copy.tones[this.tone] ?? this.tone}
            </span>
          </header>
          <p class="mv-coach-card__message">{this.message}</p>
          {secondaryList.length > 0 && (
            <ul class="mv-coach-card__secondary" aria-label={copy.secondaryAria}>
              {secondaryList.map(label => (
                <li key={label} class="mv-coach-card__chip">
                  {label}
                </li>
              ))}
            </ul>
          )}
          <slot />
        </article>
      </Host>
    );
  }
}
