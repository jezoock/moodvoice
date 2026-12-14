import { Component, Event, EventEmitter, Host, Prop, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

export interface TimelinePoint {
  id: string;
  label: string;
  score: number;
  emotion: string;
}

/**
 * Light-DOM narrative Readiness Score trend timeline (Epic 3 / Stories 3.1, 3.2, 3.5).
 * Displays chronological 1-10 readiness points with an optional baseline reference line
 * and keyboard-accessible selection.
 */
@Component({
  tag: 'mv-pattern-timeline',
  styleUrl: 'pattern-timeline.scss',
  shadow: false,
})
export class MvPatternTimeline {
  /** Chronological array of check-in data points (oldest to newest). */
  @Prop() points: TimelinePoint[] = [];

  /** Optional rolling personal baseline (1-10) drawn as a horizontal guide line. */
  @Prop() baseline: number | null = null;

  /** Narrative headline summarizing the timeframe. */
  @Prop() heading = '';

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  /** Emits the selected point id when a user clicks or presses Enter on a bar. */
  @Event() pointSelect!: EventEmitter<string>;

  render() {
    const copy = UI_STRINGS[resolveLocale(this.locale)].patternTimeline;
    const resolvedHeading = this.heading || copy.defaultHeading;
    const items = Array.isArray(this.points) ? this.points : [];
    const baselinePct =
      this.baseline !== null && !Number.isNaN(this.baseline)
        ? Math.min(100, Math.max(0, (this.baseline / 10) * 100))
        : null;

    return (
      <Host class="mv-pattern-timeline">
        <div class="mv-pattern-timeline__header">
          <h3 class="mv-pattern-timeline__heading">{resolvedHeading}</h3>
          {this.baseline !== null && !Number.isNaN(this.baseline) && (
            <span class="mv-pattern-timeline__baseline">
              {copy.baseline(this.baseline.toFixed(1))}
            </span>
          )}
        </div>

        {items.length === 0 ? (
          <p class="mv-pattern-timeline__empty">{copy.empty}</p>
        ) : (
          <div class="mv-pattern-timeline__chart" role="list" aria-label={resolvedHeading}>
            {baselinePct !== null && (
              <div
                class="mv-pattern-timeline__guide"
                style={{ bottom: `calc(${baselinePct}% * 0.72 + 1.8rem)` }}
                aria-hidden="true"
              />
            )}
            {items.map(point => {
              const clamped = Math.min(10, Math.max(1, Math.round(point.score)));
              const tier = clamped <= 3 ? 'low' : clamped <= 6 ? 'medium' : 'high';
              return (
                <button
                  key={point.id}
                  type="button"
                  role="listitem"
                  class={`mv-pattern-timeline__col mv-pattern-timeline__col--${tier}`}
                  aria-label={copy.pointAria(point.label, clamped, point.emotion)}
                  onClick={() => this.pointSelect.emit(point.id)}
                >
                  <span class="mv-pattern-timeline__score">{clamped}</span>
                  <span class="mv-pattern-timeline__track">
                    <span
                      class="mv-pattern-timeline__bar"
                      style={{ height: `${Math.max(12, clamped * 10)}%` }}
                    />
                  </span>
                  <span class="mv-pattern-timeline__label">{point.label}</span>
                </button>
              );
            })}
          </div>
        )}
      </Host>
    );
  }
}
