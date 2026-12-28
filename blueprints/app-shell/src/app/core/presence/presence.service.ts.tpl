import { DOCUMENT, isPlatformBrowser } from '@angular/common';
import { DestroyRef, Injectable, PLATFORM_ID, inject, signal } from '@angular/core';
import type { Subscription } from 'rxjs';
import { PRESENCE_TRANSPORT } from './presence.transport';
import type { PresenceEvent, PresenceStatus } from './presence.types';
import { realActivity$ } from './real-activity';

const IDLE_TIMEOUT_MS = 15 * 60 * 1000;
/** Por aquí las pestañas de la misma persona se cuentan su actividad, sin guardar nada. */
const ACTIVITY_CHANNEL = 'presence-activity';

/**
 * The status of the user of this client and of the others, in real time.
 *
 * It keeps the user as they chose while there is activity in any of their tabs, moves an `online` or
 * `busy` user to `away` after fifteen minutes without it and brings them back with the next
 * interaction. A chosen `away` or `invisible` lasts until it is changed, or for the duration chosen.
 * Every change goes to the server through the `PresenceTransport`, and what the server says (the
 * snapshot, the updates of the others and the echo of the own ones) comes back the same way.
 *
 * Whoever uses it calls `start()` after the sign-in and `stop()` after the sign-out.
 */
@Injectable({ providedIn: 'root' })
export class PresenceService {
  private readonly transport = inject(PRESENCE_TRANSPORT);
  private readonly document = inject(DOCUMENT);
  private readonly isBrowser = isPlatformBrowser(inject(PLATFORM_ID));

  private readonly _status = signal<PresenceStatus>('online');
  private readonly _durationLabel = signal<string | null>(null);
  private readonly _selfId = signal<string | null>(null);
  private readonly _users = signal<ReadonlyMap<string, PresenceStatus>>(new Map());

  /** The status of this user. */
  readonly status = this._status.asReadonly();
  /** What is left of the manual status (`14:59`, `1:00:00`, `2 d 23 h`), or null when it does not end. */
  readonly durationLabel = this._durationLabel.asReadonly();
  /** The id the server gave this client, once it has said it. */
  readonly selfId = this._selfId.asReadonly();
  /** The last status of every user the server told about, by id. */
  readonly users = this._users.asReadonly();

  private started = false;
  private manualStatus: PresenceStatus = 'online';
  private isManualAway = false;
  private isIdle = false;

  private durationTimer: ReturnType<typeof setInterval> | null = null;
  private idleTimer: ReturnType<typeof setTimeout> | null = null;
  private activitySub: Subscription | null = null;
  private otherTabs: BroadcastChannel | null = null;

  constructor() {
    inject(DestroyRef).onDestroy(() => this.stop());
  }

  /** Connects to the server and starts watching the activity of the user. */
  start(): void {
    if (this.started) return;
    this.started = true;
    this.isIdle = false;
    this.isManualAway = false;
    this.manualStatus = 'online';
    this._status.set('online');
    this.transport.connect((event) => this.onEvent(event));
    if (this.isBrowser) this.startListeners();
  }

  /**
   * Disconnects. It does not announce anything: the server marks the user as gone when the
   * connection closes (docs/presence.md explains the grace period it should wait).
   */
  stop(): void {
    if (!this.started) return;
    this.started = false;
    this.stopListeners();
    this.clearDurationTimer();
    this.transport.disconnect();
    this.isIdle = false;
    this.isManualAway = false;
    this.manualStatus = 'online';
    this._status.set('online');
    this._selfId.set(null);
    this._users.set(new Map());
  }

  /** The user chooses a status, for `durationMinutes` or until they change it. */
  setManualStatus(status: PresenceStatus, durationMinutes: number | null = null): void {
    this.isIdle = false;
    this.isManualAway = status === 'away';
    this.clearDurationTimer();
    this.patch(status, false, durationMinutes ?? undefined);
    this.manualStatus = status;
    if (durationMinutes !== null && durationMinutes > 0) this.startCountdown(durationMinutes * 60);

    if (status === 'invisible' || status === 'away') this.clearIdleTimer();
    else this.resetIdleTimer();
  }

  /**
   * Takes the status of this user from the server (another tab, the end of a duration, a restart).
   * It never sends anything back: a change that comes from the server and is sent again would loop.
   */
  syncFromServer(status: PresenceStatus, remainingSeconds?: number, chosen?: PresenceStatus): void {
    // An away nobody chose (this tab or another went idle) is taken back by the next activity.
    const automatic = status === 'away' && chosen !== undefined && chosen !== 'away';
    // The echo of the own automatic away says nothing new; anything else is what was chosen somewhere else.
    if (this.isIdle && status === 'away' && chosen === undefined) return;
    this._status.set(status);
    this.isIdle = automatic;
    this.manualStatus = automatic ? chosen : status;
    this.isManualAway = this.manualStatus === 'away';
    // The server repeats itself with every heartbeat: that is not activity, so a running clock keeps running.
    if (this.isIdle || (this.manualStatus !== 'online' && this.manualStatus !== 'busy')) this.clearIdleTimer();
    else if (this.isBrowser && this.idleTimer === null) this.resetIdleTimer();
    if (remainingSeconds && remainingSeconds > 0) this.startCountdown(remainingSeconds);
    else this.clearDurationTimer();
  }

  private onEvent(event: PresenceEvent): void {
    switch (event.type) {
      case 'welcome':
        this._selfId.set(event.userId);
        break;
      case 'snapshot': {
        this._users.set(new Map(event.users.map((user) => [user.userId, user.status])));
        const own = event.users.find((user) => user.userId === this._selfId());
        if (own) this.syncFromServer(own.status, event.timerRemainingSeconds, event.chosenStatus);
        break;
      }
      case 'update':
        this._users.update((users) => new Map(users).set(event.userId, event.status));
        if (event.userId === this._selfId()) {
          this.syncFromServer(event.status, event.timerRemainingSeconds);
        }
        break;
    }
  }

  private startListeners(): void {
    this.stopListeners();
    this.activitySub = realActivity$(this.document).subscribe(() => {
      this.otherTabs?.postMessage(null);
      this.onActivity();
    });
    if (typeof BroadcastChannel !== 'undefined') {
      this.otherTabs = new BroadcastChannel(ACTIVITY_CHANNEL);
      this.otherTabs.onmessage = () => this.onActivity();
    }
    this.resetIdleTimer();
  }

  private stopListeners(): void {
    this.activitySub?.unsubscribe();
    this.activitySub = null;
    this.otherTabs?.close();
    this.otherTabs = null;
    this.clearIdleTimer();
  }

  private onActivity(): void {
    if (this.isIdle && !this.isManualAway) {
      this.isIdle = false;
      // Automatic, so that what was chosen and how long it lasts stay as they were.
      if (this.manualStatus !== 'invisible') this.patch(this.manualStatus, true);
    }
    this.resetIdleTimer();
  }

  private resetIdleTimer(): void {
    this.clearIdleTimer();
    // The automatic away only applies to an online or busy user: invisible and a chosen away stay.
    if (this.manualStatus !== 'online' && this.manualStatus !== 'busy') return;
    this.idleTimer = setTimeout(() => {
      this.idleTimer = null;
      this.isIdle = true;
      this.patch('away', true);
    }, IDLE_TIMEOUT_MS);
  }

  private clearIdleTimer(): void {
    if (this.idleTimer !== null) {
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
    }
  }

  /** Counts down what is left, second by second. It is measured against the clock: a sleeping tab does not stretch it. */
  private startCountdown(seconds: number): void {
    this.clearDurationTimer();
    const endsAt = Date.now() + seconds * 1000;
    const tick = (): void => {
      const left = Math.ceil((endsAt - Date.now()) / 1000);
      if (left > 0) this._durationLabel.set(remainingLabel(left));
      else this.endDuration();
    };
    tick();
    this.durationTimer = setInterval(tick, 1000);
  }

  private endDuration(): void {
    this.clearDurationTimer();
    const wasIdle = this.isIdle;
    this.setManualStatus('online', null);
    // Nobody was there when it ended: the server is told the choice is over, and that they are still away.
    if (wasIdle) {
      this.clearIdleTimer();
      this.isIdle = true;
      this.patch('away', true);
    }
  }

  private patch(status: PresenceStatus, auto = false, durationMinutes?: number): void {
    this._status.set(status);
    this.transport.send({ status, auto, ...(durationMinutes ? { durationMinutes } : {}) });
  }

  private clearDurationTimer(): void {
    if (this.durationTimer !== null) {
      clearInterval(this.durationTimer);
      this.durationTimer = null;
    }
    this._durationLabel.set(null);
  }
}

/** `14:59`, `1:00:00` or, past a day, `2 d 23 h`. */
function remainingLabel(seconds: number): string {
  const two = (value: number): string => String(value).padStart(2, '0');
  const days = Math.floor(seconds / 86400);
  const hours = Math.floor((seconds % 86400) / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  if (days) return `${days} d ${hours} h`;
  return hours ? `${hours}:${two(minutes)}:${two(seconds % 60)}` : `${minutes}:${two(seconds % 60)}`;
}
