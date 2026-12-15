import { Component, Event, EventEmitter, Host, Prop, State, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

export type BreathingPattern = 'box' | '4-7-8' | 'calm';
export type BreathingPhase = 'ready' | 'inhale' | 'hold' | 'exhale' | 'rest';

interface PhaseStep {
  phase: BreathingPhase;
  seconds: number;
}

const PATTERN_STEPS: Record<BreathingPattern, PhaseStep[]> = {
  box: [
    { phase: 'inhale', seconds: 4 },
    { phase: 'hold', seconds: 4 },
    { phase: 'exhale', seconds: 4 },
    { phase: 'rest', seconds: 4 },
  ],
  '4-7-8': [
    { phase: 'inhale', seconds: 4 },
    { phase: 'hold', seconds: 7 },
    { phase: 'exhale', seconds: 8 },
  ],
  calm: [
    { phase: 'inhale', seconds: 4 },
    { phase: 'exhale', seconds: 6 },
  ],
};

/**
 * Light-DOM guided breathing pacer (Story 3.8).
 * Emits `breathingPhase` on every transition so host platforms can trigger synchronized haptics.
 * Respects `prefers-reduced-motion` while remaining clear via numeric countdown & live region.
 */
@Component({
  tag: 'mv-breathing-pacer',
  styleUrl: 'breathing-pacer.scss',
  shadow: false,
})
export class MvBreathingPacer {
  /** Breathing rhythm pattern: 'box' | '4-7-8' | 'calm'. */
  @Prop({ mutable: true }) pattern: BreathingPattern = 'calm';

  /** Target number of cycles before pausing gently. */
  @Prop() targetCycles = 4;

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  /** Emitted on each phase change to trigger subtle haptics (Story 3.8). */
  @Event() breathingPhase!: EventEmitter<{ phase: BreathingPhase; seconds: number; cycle: number }>;

  /** Emitted when the user completes all target cycles. */
  @Event() breathingComplete!: EventEmitter<{ cycles: number; pattern: BreathingPattern }>;

  @State() running = false;
  @State() stepIndex = 0;
  @State() secondsLeft = 4;
  @State() completedCycles = 0;

  private timer: ReturnType<typeof setInterval> | null = null;

  disconnectedCallback() {
    this.clearTimer();
  }

  private clearTimer() {
    if (this.timer !== null) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  private get steps(): PhaseStep[] {
    return PATTERN_STEPS[this.pattern] ?? PATTERN_STEPS.calm;
  }

  private get currentStep(): PhaseStep {
    return this.steps[this.stepIndex] ?? this.steps[0];
  }

  private start = () => {
    this.clearTimer();
    this.running = true;
    this.stepIndex = 0;
    this.completedCycles = 0;
    const first = this.steps[0];
    this.secondsLeft = first.seconds;
    this.breathingPhase.emit({ phase: first.phase, seconds: first.seconds, cycle: 1 });

    this.timer = setInterval(() => {
      if (this.secondsLeft > 1) {
        this.secondsLeft -= 1;
        return;
      }

      const nextIndex = this.stepIndex + 1;
      if (nextIndex >= this.steps.length) {
        const nextCompleted = this.completedCycles + 1;
        this.completedCycles = nextCompleted;
        if (nextCompleted >= this.targetCycles) {
          this.stop();
          this.breathingComplete.emit({ cycles: nextCompleted, pattern: this.pattern });
          return;
        }
        this.stepIndex = 0;
      } else {
        this.stepIndex = nextIndex;
      }

      const step = this.currentStep;
      this.secondsLeft = step.seconds;
      this.breathingPhase.emit({
        phase: step.phase,
        seconds: step.seconds,
        cycle: this.completedCycles + 1,
      });
    }, 1000);
  };

  private stop = () => {
    this.clearTimer();
    this.running = false;
    this.stepIndex = 0;
    this.secondsLeft = this.steps[0].seconds;
  };

  private selectPattern(next: BreathingPattern) {
    this.stop();
    this.pattern = next;
    this.secondsLeft = PATTERN_STEPS[next][0].seconds;
  }

  private phaseCue(phase: BreathingPhase): string {
    const copy = UI_STRINGS[resolveLocale(this.locale)].breathingPacer;
    if (phase === 'ready') return copy.ready;
    const pat = copy.patterns[this.pattern] ?? copy.patterns.calm;
    if (phase === 'inhale') return pat.inhale;
    if (phase === 'exhale') return pat.exhale;
    if (phase === 'hold' && 'hold' in pat) return pat.hold;
    if (phase === 'rest' && 'rest' in pat) return pat.rest;
    return copy.ready;
  }

  render() {
    const copy = UI_STRINGS[resolveLocale(this.locale)].breathingPacer;
    const phase: BreathingPhase = this.running ? this.currentStep.phase : 'ready';
    const cue = this.phaseCue(phase);
    const activeCycle = Math.min(this.completedCycles + (this.running ? 1 : 0), this.targetCycles);

    return (
      <Host class={`mv-breathing-pacer mv-breathing-pacer--${phase}`}>
        <div class="mv-breathing-pacer__patterns" role="group" aria-label={copy.groupAria}>
          {(['calm', 'box', '4-7-8'] as BreathingPattern[]).map(key => (
            <button
              type="button"
              class={{
                'mv-breathing-pacer__chip': true,
                'mv-breathing-pacer__chip--active': this.pattern === key,
              }}
              aria-pressed={String(this.pattern === key)}
              onClick={() => this.selectPattern(key)}
            >
              {copy.patterns[key].title}
            </button>
          ))}
        </div>

        <div class="mv-breathing-pacer__stage" aria-live="polite">
          <div class="mv-breathing-pacer__orb">
            <span class="mv-breathing-pacer__cue">{cue}</span>
            <span class="mv-breathing-pacer__timer">
              {this.running ? `${this.secondsLeft}s` : copy.cyclesLabel(this.targetCycles)}
            </span>
          </div>
          <p class="mv-breathing-pacer__meta">{copy.cycleMeta(activeCycle, this.targetCycles)}</p>
        </div>

        <div class="mv-breathing-pacer__actions">
          {!this.running ? (
            <button
              type="button"
              class="mv-breathing-pacer__btn mv-breathing-pacer__btn--primary"
              onClick={this.start}
            >
              {copy.start}
            </button>
          ) : (
            <button type="button" class="mv-breathing-pacer__btn" onClick={this.stop}>
              {copy.stop}
            </button>
          )}
        </div>
      </Host>
    );
  }
}
