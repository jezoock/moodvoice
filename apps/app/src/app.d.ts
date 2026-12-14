/// <reference types="svelte" />

declare namespace svelteHTML {
  interface IntrinsicElements {
    'ds-alert': Record<string, unknown>;
    'ds-badge': Record<string, unknown>;
    'ds-block': Record<string, unknown>;
    'ds-field': Record<string, unknown>;
    'ds-heading': Record<string, unknown>;
    'ds-icon': Record<string, unknown>;
    'ds-panel': Record<string, unknown>;
    'ds-panel-group': Record<string, unknown>;
    'ds-rsp': Record<string, unknown>;
    'ds-thumb': Record<string, unknown>;
    'ds-title-bar': Record<string, unknown>;
    'ds-toggle': Record<string, unknown>;
    'ds-trigger': Record<string, unknown>;
    'mv-readiness-ring': {
      score?: number | null;
      baseline?: number | null;
      label?: string;
      size?: number;
      locale?: 'en' | 'fr';
      [key: string]: unknown;
    };
    'mv-voice-waveform': {
      levels?: number[];
      active?: boolean;
      processing?: boolean;
      bars?: number;
      locale?: 'en' | 'fr';
      [key: string]: unknown;
    };
    'mv-coach-card': {
      emotion?: string;
      tone?: 'standard' | 'neutral' | 'clinical';
      message?: string;
      'processing-type'?: 'edge' | 'cloud';
      secondary?: string;
      locale?: 'en' | 'fr';
      [key: string]: unknown;
    };
    'mv-pin-pad': {
      length?: number;
      label?: string;
      error?: string;
      disabled?: boolean;
      resetToken?: number;
      locale?: 'en' | 'fr';
      onpinChange?: (event: CustomEvent<string>) => void;
      onpinComplete?: (event: CustomEvent<string>) => void;
      [key: string]: unknown;
    };
    'mv-voice-orb': {
      state?: 'idle' | 'recording' | 'processing';
      amplitude?: number;
      size?: number;
      disabled?: boolean;
      caption?: string;
      locale?: 'en' | 'fr';
      onorbToggle?: (event: CustomEvent<string>) => void;
      [key: string]: unknown;
    };
    'mv-crisis-dock': {
      elevated?: boolean;
      label?: string;
      compact?: boolean;
      locale?: 'en' | 'fr';
      oncrisisOpen?: (event: CustomEvent<void>) => void;
      [key: string]: unknown;
    };
    'mv-breathing-pacer': {
      pattern?: 'box' | '4-7-8' | 'calm';
      'target-cycles'?: number;
      targetCycles?: number;
      locale?: 'en' | 'fr';
      onbreathingPhase?: (
        event: CustomEvent<{ phase: string; seconds: number; cycle: number }>,
      ) => void;
      onbreathingComplete?: (event: CustomEvent<{ cycles: number; pattern: string }>) => void;
      [key: string]: unknown;
    };
    'mv-pattern-timeline': {
      points?: Array<{ id: string; label: string; score: number; emotion: string }>;
      baseline?: number | null;
      heading?: string;
      locale?: 'en' | 'fr';
      onpointSelect?: (event: CustomEvent<string>) => void;
      [key: string]: unknown;
    };
  }
}
