import { Component, Host, Prop, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

/**
 * Light-DOM voice amplitude waveform visualizer.
 * Renders calm bar amplitudes during voice capture and gentle idle/processing states.
 */
@Component({
  tag: 'mv-voice-waveform',
  styleUrl: 'voice-waveform.scss',
  shadow: false,
})
export class MvVoiceWaveform {
  /** Normalized amplitude samples in [0, 1]. */
  @Prop() levels: number[] = [];

  /** Whether voice capture is actively listening. */
  @Prop() active = false;

  /** Whether voice analysis is currently processing. */
  @Prop() processing = false;

  /** Number of bars to display. */
  @Prop() bars = 24;

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  private get normalizedBars(): number[] {
    const count = Math.max(8, this.bars);
    if (this.levels.length === 0) {
      return Array.from({ length: count }, (_, idx) => {
        if (!this.active && !this.processing) return 0.14;
        const wave = 0.25 + 0.35 * Math.abs(Math.sin((idx / count) * Math.PI));
        return Number(wave.toFixed(2));
      });
    }

    const padded = this.levels.slice(-count);
    while (padded.length < count) {
      padded.unshift(0.12);
    }
    return padded.map(v => Math.min(1, Math.max(0.1, v)));
  }

  render() {
    const copy = UI_STRINGS[resolveLocale(this.locale)].voiceWaveform;
    const state = this.processing ? 'processing' : this.active ? 'active' : 'idle';
    const label = this.processing ? copy.processing : this.active ? copy.active : copy.idle;

    return (
      <Host class={`mv-voice-waveform mv-voice-waveform--${state}`}>
        <div class="mv-voice-waveform__bars" role="img" aria-label={label}>
          {this.normalizedBars.map((level, index) => (
            <span
              key={index}
              class="mv-voice-waveform__bar"
              style={{
                '--mv-bar-level': `${Math.round(level * 100)}%`,
                '--mv-bar-index': `${index}`,
              }}
            />
          ))}
        </div>
      </Host>
    );
  }
}
