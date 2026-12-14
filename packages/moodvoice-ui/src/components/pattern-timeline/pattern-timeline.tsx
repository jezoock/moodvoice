import { Component, Event, EventEmitter, Host, Prop, h } from '@stencil/core';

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
  @Prop() heading = 'Readiness Trend';

  /** Emits the selected point id when a user clicks or presses Enter on a bar. */
  @Event() pointSelect!: EventEmitter<string>;

  render() {
    const items = Array.isArray(this.points) ? this.points : [];
    const baselinePct =
      this.baseline !== null && !Number.isNaN(this.baseline)
        ? Math.min(100, Math.max(0, (this.baseline / 10) * 100))
        : null;

    return (
      <Host class="mv-pattern-timeline">
        <div class="mv-pattern-timeline__header">
          <h3 class="mv-pattern-timeline__heading">{this.heading}</h3>
          {this.baseline !== null && !Number.isNaN(this.baseline) && (
            <span class="mv-pattern-timeline__baseline">
              Baseline: {this.baseline.toFixed(1)}/10
            </span>
          )}
        </div>

        {items.length === 0 ? (
          <p class="mv-pattern-timeline__empty">No check-ins recorded in this timeframe yet.</p>
        ) : (
          <div class="mv-pattern-timeline__chart" role="list" aria-label={this.heading}>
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
                  aria-label={`${point.label}: readiness ${clamped} out of 10, ${point.emotion}`}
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
