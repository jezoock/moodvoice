import { Component, Event, EventEmitter, Host, Prop, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

export type VoiceOrbState = 'idle' | 'recording' | 'processing';

/**
 * Light-DOM primary 1-tap voice capture trigger ("Quiet Coach" core interaction).
 * Supports 64px / 80px / 96px responsive sizing (ux-design-specification.md) and WCAG labels.
 */
@Component({
  tag: 'mv-voice-orb',
  styleUrl: 'voice-orb.scss',
  shadow: false,
})
export class MvVoiceOrb {
  /** Current capture phase. */
  @Prop() state: VoiceOrbState = 'idle';

  /** Live normalized amplitude in [0, 1] used for subtle ring feedback during recording. */
  @Prop() amplitude = 0;

  /** Diameter in px (64 compact, 80 standard, 96 large). */
  @Prop() size = 84;

  /** Disables interaction (e.g., while missing consent or processing). */
  @Prop() disabled = false;

  /** Optional caption shown beneath the orb. */
  @Prop() caption = '';

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  /** Emitted when the user activates the voice orb. */
  @Event() orbToggle!: EventEmitter<VoiceOrbState>;

  private get ariaLabel(): string {
    const copy = UI_STRINGS[resolveLocale(this.locale)].voiceOrb;
    switch (this.state) {
      case 'recording':
        return copy.ariaRecording;
      case 'processing':
        return copy.ariaProcessing;
      default:
        return copy.ariaIdle;
    }
  }

  private get defaultCaption(): string {
    if (this.caption) return this.caption;
    const copy = UI_STRINGS[resolveLocale(this.locale)].voiceOrb;
    switch (this.state) {
      case 'recording':
        return copy.captionRecording;
      case 'processing':
        return copy.captionProcessing;
      default:
        return copy.captionIdle;
    }
  }

  private handleClick = (): void => {
    if (this.disabled || this.state === 'processing') return;
    this.orbToggle.emit(this.state);
  };

  render() {
    const scale =
      this.state === 'recording' ? 1 + Math.min(1, Math.max(0, this.amplitude)) * 0.24 : 1;

    return (
      <Host class={`mv-voice-orb mv-voice-orb--${this.state}`}>
        <div class="mv-voice-orb__wrap">
          <span
            class="mv-voice-orb__halo"
            aria-hidden="true"
            style={{
              width: `${this.size + 28}px`,
              height: `${this.size + 28}px`,
              transform: `scale(${scale.toFixed(3)})`,
            }}
          />
          <button
            type="button"
            class="mv-voice-orb__button"
            aria-label={this.ariaLabel}
            aria-pressed={this.state === 'recording' ? 'true' : 'false'}
            aria-busy={this.state === 'processing' ? 'true' : 'false'}
            disabled={this.disabled || this.state === 'processing'}
            style={{ width: `${this.size}px`, height: `${this.size}px` }}
            onClick={this.handleClick}
          >
            {this.state === 'recording' ? (
              <span class="mv-voice-orb__stop-glyph" aria-hidden="true" />
            ) : this.state === 'processing' ? (
              <span class="mv-voice-orb__spinner" aria-hidden="true" />
            ) : (
              <svg
                class="mv-voice-orb__mic"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
                stroke-linejoin="round"
                aria-hidden="true"
              >
                <rect x="9" y="2" width="6" height="12" rx="3" />
                <path d="M5 10a7 7 0 0 0 14 0" />
                <line x1="12" y1="17" x2="12" y2="21" />
                <line x1="8" y1="21" x2="16" y2="21" />
              </svg>
            )}
          </button>
        </div>
        <p class="mv-voice-orb__caption" aria-live="polite">
          {this.defaultCaption}
        </p>
      </Host>
    );
  }
}
