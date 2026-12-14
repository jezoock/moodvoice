import { Component, Host, Prop, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

/**
 * Light-DOM Readiness Score gauge (1-10) with personal baseline comparison.
 * Follows dot-stash Light-DOM & WCAG 2.1 AA conventions (ux-design-specification.md).
 */
@Component({
  tag: 'mv-readiness-ring',
  styleUrl: 'readiness-ring.scss',
  shadow: false,
})
export class MvReadinessRing {
  /** Readiness score from 1 to 10, or null when no check-in exists yet. */
  @Prop() score: number | null = null;

  /** Personal 7-day rolling baseline score, if available. */
  @Prop() baseline: number | null = null;

  /** Optional label above or below the numeric score. */
  @Prop() label = '';

  /** Ring diameter in pixels (responsive: 180 compact, 220 standard, 260 large). */
  @Prop() size = 210;

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  private get clampedScore(): number | null {
    if (this.score === null || Number.isNaN(this.score)) return null;
    return Math.min(10, Math.max(1, Math.round(this.score)));
  }

  private get resolvedLabel(): string {
    return this.label || UI_STRINGS[resolveLocale(this.locale)].readinessRing.defaultLabel;
  }

  private get baselineComparisonText(): string {
    const copy = UI_STRINGS[resolveLocale(this.locale)].readinessRing;
    const score = this.clampedScore;
    if (score === null) return copy.empty;
    if (this.baseline === null || Number.isNaN(this.baseline)) {
      return copy.building;
    }
    const diff = score - this.baseline;
    const usual = this.baseline.toFixed(1);
    if (Math.abs(diff) < 0.4) return copy.atBaseline(usual);
    return diff > 0 ? copy.higher(usual) : copy.lower(usual);
  }

  private get accessibleLabel(): string {
    const copy = UI_STRINGS[resolveLocale(this.locale)].readinessRing;
    const score = this.clampedScore;
    if (score === null) return copy.ariaEmpty(this.resolvedLabel);
    return copy.ariaScored(this.resolvedLabel, score, this.baselineComparisonText);
  }

  render() {
    const score = this.clampedScore;
    const stroke = 12;
    const radius = (this.size - stroke * 2) / 2;
    const circumference = 2 * Math.PI * radius;
    const progress = score !== null ? score / 10 : 0;
    const dashOffset = circumference * (1 - progress);
    const tier = score === null ? 'empty' : score <= 3 ? 'low' : score <= 6 ? 'medium' : 'high';

    return (
      <Host class={`mv-readiness-ring mv-readiness-ring--${tier}`}>
        <div
          class="mv-readiness-ring__frame"
          role="img"
          aria-label={this.accessibleLabel}
          style={{ width: `${this.size}px`, height: `${this.size}px` }}
        >
          <svg
            class="mv-readiness-ring__svg"
            viewBox={`0 0 ${this.size} ${this.size}`}
            aria-hidden="true"
          >
            <circle
              class="mv-readiness-ring__track"
              cx={this.size / 2}
              cy={this.size / 2}
              r={radius}
              stroke-width={stroke}
            />
            <circle
              class="mv-readiness-ring__fill"
              cx={this.size / 2}
              cy={this.size / 2}
              r={radius}
              stroke-width={stroke}
              stroke-dasharray={`${circumference}`}
              stroke-dashoffset={`${dashOffset}`}
              transform={`rotate(-90 ${this.size / 2} ${this.size / 2})`}
            />
          </svg>
          <div class="mv-readiness-ring__center">
            <span class="mv-readiness-ring__label">{this.resolvedLabel}</span>
            <span class="mv-readiness-ring__value">{score !== null ? score : '--'}</span>
            <span class="mv-readiness-ring__scale" aria-hidden="true">
              / 10
            </span>
          </div>
        </div>
        <p class="mv-readiness-ring__baseline">{this.baselineComparisonText}</p>
      </Host>
    );
  }
}
