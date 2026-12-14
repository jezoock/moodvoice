import { resolveGuardRedirect, type AppRoute } from '../router/guards';
import {
  bootstrapAppState,
  getRecentCheckIns,
  getSyncStatus,
  lockSession,
  triggerSyncNow,
  type AppBootstrapState,
  type CheckInRecord,
  type SyncStatus,
  type ToneLevel,
} from '../tauri/client';

class MoodVoiceAppStore {
  boot = $state<AppBootstrapState | null>(null);
  currentRoute = $state<AppRoute>('/');
  previousRoute = $state<AppRoute | null>(null);
  theme = $state<'dark' | 'light'>('dark');
  toneOverride = $state<ToneLevel | null>(null);
  recentCheckIns = $state<CheckInRecord[]>([]);
  syncStatus = $state<SyncStatus>({
    isOnline: typeof navigator !== 'undefined' ? navigator.onLine : true,
    isSignedIn: false,
    cloudEmail: null,
    cloudApiUrl: 'http://localhost:8085',
    pendingCount: 0,
    lastSyncedAt: null,
    lastError: null,
  });
  isSyncing = $state(false);
  browserOnline = $state(typeof navigator !== 'undefined' ? navigator.onLine : true);
  loading = $state(true);
  error = $state<string | null>(null);

  isOffline = $derived(!this.browserOnline || !this.syncStatus.isOnline);

  activeTone = $derived<ToneLevel>(
    this.toneOverride ?? this.boot?.activeTone ?? 'standard',
  );

  effectiveRoute = $derived<AppRoute>(
    this.boot
      ? (resolveGuardRedirect(this.currentRoute, this.boot) ?? this.currentRoute)
      : this.currentRoute,
  );

  async init(): Promise<void> {
    this.loading = true;
    this.error = null;
    try {
      await this.refresh();
      await this.refreshSyncStatus();
    } catch (err) {
      this.error = err instanceof Error ? err.message : String(err);
    } finally {
      this.loading = false;
    }
  }

  async refresh(): Promise<void> {
    const next = await bootstrapAppState();
    this.boot = next;
    if (next.isAuthenticated) {
      this.recentCheckIns = await getRecentCheckIns(10);
    }
    const redirect = resolveGuardRedirect(this.currentRoute, next);
    if (redirect) {
      this.currentRoute = redirect;
    }
  }

  async refreshSyncStatus(): Promise<void> {
    try {
      const status = await getSyncStatus();
      this.syncStatus = status;
    } catch {
      // Offline mode degrades gracefully without error dialogs (Story 7.5 / NFR21)
      this.syncStatus = { ...this.syncStatus, isOnline: false };
    }
  }

  /**
   * Handles OS/browser connectivity transitions (Stories 7.5 & 7.6).
   * Automatically triggers background sync when coming back online with queued data.
   */
  async handleNetworkChange(online: boolean): Promise<void> {
    this.browserOnline = online;
    if (!online) {
      this.syncStatus = { ...this.syncStatus, isOnline: false };
      return;
    }
    await this.refreshSyncStatus();
    if (this.syncStatus.isSignedIn && this.syncStatus.isOnline) {
      await this.syncNow();
    }
  }

  async syncNow(): Promise<void> {
    if (this.isSyncing) return;
    this.isSyncing = true;
    try {
      const next = await triggerSyncNow();
      this.syncStatus = next;
      if (this.boot?.isAuthenticated) {
        await this.refresh();
      }
    } catch {
      await this.refreshSyncStatus();
    } finally {
      this.isSyncing = false;
    }
  }

  applySyncStatus(status: SyncStatus): void {
    this.syncStatus = status;
  }

  applyBootState(next: AppBootstrapState, targetRoute?: AppRoute): void {
    this.boot = next;
    const desired = targetRoute ?? this.currentRoute;
    this.currentRoute = resolveGuardRedirect(desired, next) ?? desired;
  }

  navigate(route: AppRoute): void {
    if (route === '/crisis') {
      if (this.currentRoute !== '/crisis') {
        this.previousRoute = this.currentRoute;
      }
      this.currentRoute = '/crisis';
      return;
    }
    this.previousRoute = this.currentRoute;
    this.currentRoute = this.boot
      ? (resolveGuardRedirect(route, this.boot) ?? route)
      : route;
  }

  goBackFromCrisis(): void {
    const fallback =
      this.previousRoute && this.previousRoute !== '/crisis' ? this.previousRoute : '/';
    this.navigate(fallback);
  }

  async lock(): Promise<void> {
    await lockSession();
    await this.refresh();
  }

  toggleTheme(): void {
    this.theme = this.theme === 'dark' ? 'light' : 'dark';
  }

  setToneOverride(tone: ToneLevel | null): void {
    this.toneOverride = tone;
  }
}

export const appStore = new MoodVoiceAppStore();
