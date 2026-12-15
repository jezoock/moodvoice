import { Component, Event, EventEmitter, Host, Prop, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

/**
 * Light-DOM always-accessible emergency resource trigger (FR22 / UX 56x56px target).
 * Calm and unobtrusive in standard/neutral states, highlighted in clinical/crisis mode.
 */
@Component({
  tag: 'mv-crisis-dock',
  styleUrl: 'crisis-dock.scss',
  shadow: false,
})
export class MvCrisisDock {
  /** Whether the app is currently in elevated / clinical tone. */
  @Prop() elevated = false;

  /** Button text shown alongside the calm lifeline icon. */
  @Prop() label = '';

  /** Compact mode for top bars or mobile headers while keeping >=56px touch area. */
  @Prop() compact = false;

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  /** Emitted when the user taps the crisis resource trigger. */
  @Event() crisisOpen!: EventEmitter<void>;

  render() {
    const copy = UI_STRINGS[resolveLocale(this.locale)].crisisDock;
    const resolvedLabel = this.label || copy.defaultLabel;

    return (
      <Host
        class={{
          'mv-crisis-dock': true,
          'mv-crisis-dock--elevated': this.elevated,
          'mv-crisis-dock--compact': this.compact,
        }}
      >
        <button
          type="button"
          class="mv-crisis-dock__button mv-crisis-target"
          aria-label={copy.ariaLabel}
          onClick={() => this.crisisOpen.emit()}
        >
          <svg
            class="mv-crisis-dock__icon"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <circle cx="12" cy="12" r="10" />
            <line x1="12" y1="8" x2="12" y2="16" />
            <line x1="8" y1="12" x2="16" y2="12" />
          </svg>
          {!this.compact && <span class="mv-crisis-dock__label">{resolvedLabel}</span>}
        </button>
      </Host>
    );
  }
}
