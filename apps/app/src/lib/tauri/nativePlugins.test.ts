import { describe, expect, it } from 'vitest';
import {
  authenticateWithBiometrics,
  checkBiometricAvailability,
  sendOsNotification,
} from './nativePlugins';

describe('nativePlugins browser fallback', () => {
  it('reports biometrics unavailable outside native mobile Tauri runtime', async () => {
    const status = await checkBiometricAvailability();
    expect(status).toEqual({ available: false, kind: 'none' });
    expect(await authenticateWithBiometrics('Unlock vault')).toBe(false);
  });

  it('dispatches preview OS notification cleanly when outside Tauri runtime', async () => {
    const res = await sendOsNotification('MoodVoice', 'Quiet Coach check-in');
    expect(res.delivered).toBe(true);
    expect(['preview', 'web']).toContain(res.channel);
  });
});
