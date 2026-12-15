import { Component, Event, EventEmitter, Host, Prop, State, Watch, h } from '@stencil/core';
import { UI_STRINGS, resolveLocale, type MvLocale } from '../../utils/i18n';

/**
 * Light-DOM accessible numeric PIN pad for mobile touch (>=48px keys) and desktop keyboard entry.
 * Emits `pinChange` on every digit change and `pinComplete` once `length` digits are entered.
 */
@Component({
  tag: 'mv-pin-pad',
  styleUrl: 'pin-pad.scss',
  shadow: false,
})
export class MvPinPad {
  /** Number of PIN digits required (default 6). */
  @Prop() length = 6;

  /** Optional heading/instruction label read by screen readers. */
  @Prop() label = '';

  /** UI locale ('en' | 'fr'). */
  @Prop() locale: MvLocale = 'en';

  /** Optional error message displayed below the indicator dots. */
  @Prop() error = '';

  /** Disables keypad input while verifying or locked out. */
  @Prop() disabled = false;

  /** Increment this counter from parent to clear the current PIN buffer. */
  @Prop() resetToken = 0;

  @State() private digits = '';

  /** Emitted whenever the entered digit string changes. */
  @Event() pinChange!: EventEmitter<string>;

  /** Emitted when the entered PIN reaches `length` digits. */
  @Event() pinComplete!: EventEmitter<string>;

  @Watch('resetToken')
  handleResetToken(): void {
    this.digits = '';
    this.pinChange.emit('');
  }

  private appendDigit(digit: string): void {
    if (this.disabled || this.digits.length >= this.length) return;
    const next = `${this.digits}${digit}`;
    this.digits = next;
    this.pinChange.emit(next);
    if (next.length === this.length) {
      this.pinComplete.emit(next);
    }
  }

  private removeDigit(): void {
    if (this.disabled || this.digits.length === 0) return;
    const next = this.digits.slice(0, -1);
    this.digits = next;
    this.pinChange.emit(next);
  }

  private clearAll(): void {
    if (this.disabled || this.digits.length === 0) return;
    this.digits = '';
    this.pinChange.emit('');
  }

  private handleKeyDown = (event: KeyboardEvent): void => {
    if (this.disabled) return;
    if (/^[0-9]$/.test(event.key)) {
      event.preventDefault();
      this.appendDigit(event.key);
    } else if (event.key === 'Backspace') {
      event.preventDefault();
      this.removeDigit();
    } else if (event.key === 'Escape') {
      event.preventDefault();
      this.clearAll();
    }
  };

  render() {
    const copy = UI_STRINGS[resolveLocale(this.locale)].pinPad;
    const resolvedLabel = this.label || copy.defaultLabel;
    const slots = Array.from({ length: this.length }, (_, i) => i < this.digits.length);
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];

    return (
      <Host class="mv-pin-pad" onKeyDown={this.handleKeyDown}>
        <div
          class="mv-pin-pad__container"
          role="group"
          aria-label={resolvedLabel}
          tabIndex={0}
        >
          <p class="mv-pin-pad__label">{resolvedLabel}</p>

          <div
            class="mv-pin-pad__dots"
            role="status"
            aria-live="polite"
            aria-label={copy.statusAria(this.digits.length, this.length)}
          >
            {slots.map((filled, index) => (
              <span
                key={index}
                class={{
                  'mv-pin-pad__dot': true,
                  'mv-pin-pad__dot--filled': filled,
                  'mv-pin-pad__dot--error': Boolean(this.error),
                }}
                aria-hidden="true"
              />
            ))}
          </div>

          {this.error && (
            <p class="mv-pin-pad__error" role="alert">
              {this.error}
            </p>
          )}

          <div class="mv-pin-pad__grid">
            {keys.map(digit => (
              <button
                key={digit}
                type="button"
                class="mv-pin-pad__key"
                disabled={this.disabled}
                aria-label={copy.digitAria(digit)}
                onClick={() => this.appendDigit(digit)}
              >
                {digit}
              </button>
            ))}

            <button
              type="button"
              class="mv-pin-pad__key mv-pin-pad__key--secondary"
              disabled={this.disabled || this.digits.length === 0}
              aria-label={copy.clearAria}
              onClick={() => this.clearAll()}
            >
              {copy.clear}
            </button>

            <button
              type="button"
              class="mv-pin-pad__key"
              disabled={this.disabled}
              aria-label={copy.digitAria('0')}
              onClick={() => this.appendDigit('0')}
            >
              0
            </button>

            <button
              type="button"
              class="mv-pin-pad__key mv-pin-pad__key--secondary"
              disabled={this.disabled || this.digits.length === 0}
              aria-label={copy.deleteAria}
              onClick={() => this.removeDigit()}
            >
              ⌫
            </button>
          </div>
        </div>
      </Host>
    );
  }
}
