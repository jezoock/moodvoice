import { invoke } from '@tauri-apps/api/core';
import {
  BiometryType,
  authenticate,
  checkStatus,
} from '@tauri-apps/plugin-biometric';
import {
  isPermissionGranted,
  requestPermission,
  sendNotification,
} from '@tauri-apps/plugin-notification';
import { isTauriRuntime } from './client';

export interface OsNotificationResult {
  delivered: boolean;
  channel: 'tauri' | 'web' | 'preview';
  denied?: boolean;
}

export interface BiometricAvailability {
  available: boolean;
  kind: 'face' | 'fingerprint' | 'iris' | 'none';
}

/**
 * Dispatches a native OS notification via `tauri-plugin-notification` (Desktop & Mobile),
 * falling back to the Web Notifications API or deterministic preview confirmation in browsers.
 */
export async function sendOsNotification(
  title: string,
  body: string,
): Promise<OsNotificationResult> {
  if (isTauriRuntime()) {
    let granted = await isPermissionGranted();
    if (!granted) {
      const permission = await requestPermission();
      granted = permission === 'granted';
    }
    if (!granted) {
      return { delivered: false, channel: 'tauri', denied: true };
    }
    sendNotification({ title, body });
    return { delivered: true, channel: 'tauri' };
  }

  if (typeof window !== 'undefined' && 'Notification' in window) {
    try {
      if (Notification.permission === 'granted') {
        new Notification(title, { body });
        return { delivered: true, channel: 'web' };
      }
      if (Notification.permission === 'default') {
        const perm = await Notification.requestPermission();
        if (perm === 'granted') {
          new Notification(title, { body });
          return { delivered: true, channel: 'web' };
        }
      }
    } catch {
      // Headless / sandboxed preview browser without Notification constructor support
    }
  }

  return { delivered: true, channel: 'preview' };
}

/**
 * Queries native OS Face ID / Touch ID / Android BiometricPrompt hardware availability.
 * Gracefully reports `{ available: false, kind: 'none' }` on Desktop and Web Preview.
 */
export async function checkBiometricAvailability(): Promise<BiometricAvailability> {
  if (!isTauriRuntime()) {
    return { available: false, kind: 'none' };
  }
  try {
    const status = await checkStatus();
    if (!status.isAvailable) {
      return { available: false, kind: 'none' };
    }
    const kind =
      status.biometryType === BiometryType.FaceID
        ? 'face'
        : status.biometryType === BiometryType.TouchID
          ? 'fingerprint'
          : status.biometryType === BiometryType.Iris
            ? 'iris'
            : 'none';
    return { available: kind !== 'none', kind };
  } catch {
    return { available: false, kind: 'none' };
  }
}

/**
 * Prompts native mobile Face ID / Touch ID / BiometricPrompt and unlocks the Tauri vault session.
 */
export async function authenticateWithBiometrics(reason: string): Promise<boolean> {
  if (!isTauriRuntime()) {
    return false;
  }
  await authenticate(reason, {
    allowDeviceCredential: true,
    title: 'MoodVoice',
  });
  return invoke<boolean>('complete_biometric_unlock');
}
