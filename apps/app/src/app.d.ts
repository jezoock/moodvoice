/// <reference types="svelte" />

declare namespace svelteHTML {
  interface IntrinsicElements {
    'ds-alert': Record<string, unknown>;
    'ds-badge': Record<string, unknown>;
    'ds-block': Record<string, unknown>;
    'ds-heading': Record<string, unknown>;
    'ds-icon': Record<string, unknown>;
    'ds-panel': Record<string, unknown>;
    'ds-panel-group': Record<string, unknown>;
    'ds-rsp': Record<string, unknown>;
    'ds-title-bar': Record<string, unknown>;
    'ds-toggle': Record<string, unknown>;
    'ds-trigger': Record<string, unknown>;
    'mv-readiness-ring': {
      score?: number | null;
      baseline?: number | null;
      label?: string;
      size?: number;
      [key: string]: unknown;
    };
    'mv-voice-waveform': {
      levels?: number[];
      active?: boolean;
      processing?: boolean;
      bars?: number;
      [key: string]: unknown;
    };
    'mv-coach-card': {
      emotion?: string;
      tone?: 'standard' | 'neutral' | 'clinical';
      message?: string;
      'processing-type'?: 'edge' | 'cloud';
      secondary?: string;
      [key: string]: unknown;
    };
  }
}
