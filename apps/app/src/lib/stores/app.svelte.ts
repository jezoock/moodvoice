import { resolveGuardRedirect, type AppRoute } from '../router/guards';
import {
  bootstrapAppState,
  getRecentCheckIns,
  lockSession,
  type AppBootstrapState,
  type CheckInRecord,
  type ToneLevel,
} from '../tauri/client';

class MoodVoiceAppStore {
  boot = $state<AppBootstrapState | null>(null);
  currentRoute = $state<AppRoute>('/');
  previousRoute = $state<AppRoute | null>(null);
  theme = $state<'dark' | 'light'>('dark');
  toneOverride = $state<ToneLevel | null>(null);
  recentCheckIns = $state<CheckInRecord[]>([]);
  loading = $state(true);
  error = $state<string | null>(null);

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
    const fallback = this.previousRoute && this.previousRoute !== '/crisis' ? this.previousRoute : '/';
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
