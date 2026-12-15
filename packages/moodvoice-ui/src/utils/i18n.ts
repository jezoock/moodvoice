export type MvLocale = 'en' | 'fr';

export function resolveLocale(locale?: string): MvLocale {
  return locale?.toLowerCase().startsWith('fr') ? 'fr' : 'en';
}

export const UI_STRINGS = {
  en: {
    pinPad: {
      defaultLabel: 'Enter your PIN',
      clear: 'Clear',
      clearAria: 'Clear PIN',
      deleteAria: 'Delete last digit',
      digitAria: (d: string) => `Digit ${d}`,
      statusAria: (entered: number, total: number) => `${entered} of ${total} digits entered`,
    },
    voiceOrb: {
      ariaRecording: 'Stop voice check-in',
      ariaProcessing: 'Analyzing your voice',
      ariaIdle: 'Start voice check-in',
      captionRecording: 'Listening… tap to finish',
      captionProcessing: 'Understanding your voice…',
      captionIdle: 'Ready when you are',
    },
    voiceWaveform: {
      processing: 'Analyzing your voice',
      active: 'Listening to your voice',
      idle: 'Voice waveform ready',
    },
    crisisDock: {
      defaultLabel: 'Support & Crisis Resources',
      ariaLabel: 'Emergency resources, always available',
    },
    readinessRing: {
      defaultLabel: 'Readiness Score',
      empty: 'Complete a voice check-in',
      building: 'Building your personal baseline',
      atBaseline: (usual: string) => `Right around your usual ${usual}`,
      higher: (usual: string) => `Higher than your usual ${usual}`,
      lower: (usual: string) => `Lower than your usual ${usual}`,
      ariaEmpty: (label: string) => `${label}: no check-in yet`,
      ariaScored: (label: string, score: number, comparison: string) =>
        `${label}: ${score} out of 10. ${comparison}`,
    },
    coachCard: {
      listening: 'Listening',
      edge: 'On-device',
      cloud: 'Cloud',
      secondaryAria: 'Secondary emotional nuances',
      tones: {
        standard: 'standard',
        neutral: 'neutral',
        clinical: 'clinical',
      },
    },
    breathingPacer: {
      groupAria: 'Breathing rhythm',
      ready: 'Ready to breathe',
      cyclesLabel: (n: number) => `${n} cycles`,
      cycleMeta: (current: number, total: number) => `Cycle ${current} of ${total}`,
      start: 'Start Guided Breathing',
      stop: 'Pause & Reset',
      patterns: {
        box: {
          title: 'Box Breathing (4-4-4-4)',
          inhale: 'Breathe in',
          hold: 'Hold gently',
          exhale: 'Breathe out',
          rest: 'Rest',
        },
        '4-7-8': {
          title: 'Calming 4-7-8',
          inhale: 'Breathe in',
          hold: 'Hold softly',
          exhale: 'Slow exhale',
        },
        calm: {
          title: 'Gentle Coherent (4-6)',
          inhale: 'Breathe in',
          exhale: 'Long exhale',
        },
      },
    },
    patternTimeline: {
      defaultHeading: 'Readiness Trend',
      baseline: (v: string) => `Baseline: ${v}/10`,
      empty: 'No check-ins recorded in this timeframe yet.',
      pointAria: (label: string, score: number, emotion: string) =>
        `${label}: readiness ${score} out of 10, ${emotion}`,
    },
  },
  fr: {
    pinPad: {
      defaultLabel: 'Saisissez votre code PIN',
      clear: 'Effacer',
      clearAria: 'Effacer le code PIN',
      deleteAria: 'Supprimer le dernier chiffre',
      digitAria: (d: string) => `Chiffre ${d}`,
      statusAria: (entered: number, total: number) =>
        `${entered} chiffre(s) saisi(s) sur ${total}`,
    },
    voiceOrb: {
      ariaRecording: 'Arrêter le check-in vocal',
      ariaProcessing: 'Analyse de votre voix en cours',
      ariaIdle: 'Démarrer le check-in vocal',
      captionRecording: 'Écoute en cours… appuyez pour terminer',
      captionProcessing: 'Analyse de votre voix…',
      captionIdle: 'Prêt quand vous l’êtes',
    },
    voiceWaveform: {
      processing: 'Analyse de votre voix en cours',
      active: 'Écoute de votre voix',
      idle: 'Forme d’onde vocale prête',
    },
    crisisDock: {
      defaultLabel: 'Aide & Ressources d’urgence',
      ariaLabel: 'Ressources d’urgence, toujours accessibles',
    },
    readinessRing: {
      defaultLabel: 'Score de disponibilité',
      empty: 'Effectuez un check-in vocal',
      building: 'Construction de votre référence personnelle',
      atBaseline: (usual: string) => `Proche de votre moyenne (${usual})`,
      higher: (usual: string) => `Au-dessus de votre moyenne (${usual})`,
      lower: (usual: string) => `En dessous de votre moyenne (${usual})`,
      ariaEmpty: (label: string) => `${label} : aucun check-in pour le moment`,
      ariaScored: (label: string, score: number, comparison: string) =>
        `${label} : ${score} sur 10. ${comparison}`,
    },
    coachCard: {
      listening: 'À l’écoute',
      edge: 'Sur l’appareil',
      cloud: 'Cloud',
      secondaryAria: 'Nuances émotionnelles secondaires',
      tones: {
        standard: 'standard',
        neutral: 'neutre',
        clinical: 'clinique',
      },
    },
    breathingPacer: {
      groupAria: 'Rythme de respiration',
      ready: 'Prêt à respirer',
      cyclesLabel: (n: number) => `${n} cycles`,
      cycleMeta: (current: number, total: number) => `Cycle ${current} sur ${total}`,
      start: 'Démarrer la respiration guidée',
      stop: 'Pause & Réinitialiser',
      patterns: {
        box: {
          title: 'Respiration carrée (4-4-4-4)',
          inhale: 'Inspirez',
          hold: 'Retenez doucement',
          exhale: 'Expirez',
          rest: 'Pause',
        },
        '4-7-8': {
          title: 'Apaisement 4-7-8',
          inhale: 'Inspirez',
          hold: 'Retenez calmement',
          exhale: 'Expiration lente',
        },
        calm: {
          title: 'Cohérence douce (4-6)',
          inhale: 'Inspirez',
          exhale: 'Longue expiration',
        },
      },
    },
    patternTimeline: {
      defaultHeading: 'Tendance de disponibilité',
      baseline: (v: string) => `Référence : ${v}/10`,
      empty: 'Aucun check-in enregistré sur cette période.',
      pointAria: (label: string, score: number, emotion: string) =>
        `${label} : disponibilité ${score} sur 10, ${emotion}`,
    },
  },
} as const;
