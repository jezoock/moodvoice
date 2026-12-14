// Tree-shaken registration of dot-stash (ds-*) and @moodvoice/ui (mv-*) custom elements.
// Both packages compile with `externalRuntime: true`, sharing a single @stencil/core runtime.

import { defineCustomElement as defineDsAlert } from 'dot-stash/components/ds-alert.js';
import { defineCustomElement as defineDsBadge } from 'dot-stash/components/ds-badge.js';
import { defineCustomElement as defineDsBlock } from 'dot-stash/components/ds-block.js';
import { defineCustomElement as defineDsField } from 'dot-stash/components/ds-field.js';
import { defineCustomElement as defineDsHeading } from 'dot-stash/components/ds-heading.js';
import { defineCustomElement as defineDsIcon } from 'dot-stash/components/ds-icon.js';
import { defineCustomElement as defineDsPanel } from 'dot-stash/components/ds-panel.js';
import { defineCustomElement as defineDsPanelGroup } from 'dot-stash/components/ds-panel-group.js';
import { defineCustomElement as defineDsRsp } from 'dot-stash/components/ds-rsp.js';
import { defineCustomElement as defineDsThumb } from 'dot-stash/components/ds-thumb.js';
import { defineCustomElement as defineDsTitleBar } from 'dot-stash/components/ds-title-bar.js';
import { defineCustomElement as defineDsToggle } from 'dot-stash/components/ds-toggle.js';
import { defineCustomElement as defineDsTrigger } from 'dot-stash/components/ds-trigger.js';

import { defineCustomElement as defineMvBreathingPacer } from '@moodvoice/ui/components/mv-breathing-pacer.js';
import { defineCustomElement as defineMvCoachCard } from '@moodvoice/ui/components/mv-coach-card.js';
import { defineCustomElement as defineMvCrisisDock } from '@moodvoice/ui/components/mv-crisis-dock.js';
import { defineCustomElement as defineMvPatternTimeline } from '@moodvoice/ui/components/mv-pattern-timeline.js';
import { defineCustomElement as defineMvPinPad } from '@moodvoice/ui/components/mv-pin-pad.js';
import { defineCustomElement as defineMvReadinessRing } from '@moodvoice/ui/components/mv-readiness-ring.js';
import { defineCustomElement as defineMvVoiceOrb } from '@moodvoice/ui/components/mv-voice-orb.js';
import { defineCustomElement as defineMvVoiceWaveform } from '@moodvoice/ui/components/mv-voice-waveform.js';

let registered = false;

export function registerDesignSystem(): void {
  if (registered) return;
  registered = true;

  // dot-stash core elements
  defineDsAlert();
  defineDsBadge();
  defineDsBlock();
  defineDsField();
  defineDsHeading();
  defineDsIcon();
  defineDsPanel();
  defineDsPanelGroup();
  defineDsRsp();
  defineDsThumb();
  defineDsTitleBar();
  defineDsToggle();
  defineDsTrigger();

  // MoodVoice domain elements
  defineMvReadinessRing();
  defineMvVoiceWaveform();
  defineMvCoachCard();
  defineMvPinPad();
  defineMvVoiceOrb();
  defineMvCrisisDock();
  defineMvBreathingPacer();
  defineMvPatternTimeline();
}
