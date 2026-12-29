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
 * El estado del usuario de este cliente y de los demás, en tiempo real.
 *
 * Mantiene al usuario como eligió mientras hay actividad en alguna de sus pestañas, pasa a `away` a un usuario
 * `online` o `busy` tras quince minutos sin ella y lo recupera con la siguiente
 * interacción. Un `away` o `invisible` elegidos duran hasta que se cambien, o lo que dure lo elegido.
 * Cada cambio va al servidor por el `PresenceTransport`, y lo que dice el servidor (la
 * foto inicial, las actualizaciones de los demás y el eco de las propias) vuelve por el mismo camino.
 *
 * Quien lo usa llama a `start()` tras iniciar sesión y a `stop()` tras cerrarla.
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

  /** El estado de este usuario. */
  readonly status = this._status.asReadonly();
  /** Lo que queda del estado manual (`14:59`, `1:00:00`, `2 d 23 h`), o null cuando no termina. */
  readonly durationLabel = this._durationLabel.asReadonly();
  /** El id que el servidor dio a este cliente, una vez que lo ha dicho. */
  readonly selfId = this._selfId.asReadonly();
  /** El último estado de cada usuario del que habló el servidor, por id. */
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

  /** Se conecta al servidor y empieza a vigilar la actividad del usuario. */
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
   * Se desconecta. No anuncia nada: el servidor marca al usuario como ausente cuando
   * se cierra la conexión (docs/presence.md explica el periodo de gracia que debe esperar).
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

  /** El usuario elige un estado, por `durationMinutes` o hasta que lo cambie. */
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
   * Toma del servidor el estado de este usuario (otra pestaña, el fin de una duración, un reinicio).
   * Nunca devuelve nada: un cambio que viene del servidor y se vuelve a enviar daría vueltas.
   */
  syncFromServer(status: PresenceStatus, remainingSeconds?: number, chosen?: PresenceStatus): void {
    // Un ausente que nadie eligió (esta pestaña u otra quedó inactiva) lo quita la siguiente actividad.
    const automatic = status === 'away' && chosen !== undefined && chosen !== 'away';
    // El eco del propio ausente automático no dice nada nuevo; cualquier otra cosa se eligió en otro sitio.
    if (this.isIdle && status === 'away' && chosen === undefined) return;
    this._status.set(status);
    this.isIdle = automatic;
    this.manualStatus = automatic ? chosen : status;
    this.isManualAway = this.manualStatus === 'away';
    // El servidor se repite con cada latido: eso no es actividad, así que el reloj en marcha sigue en marcha.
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
      // Automático, para que lo elegido y lo que dura queden como estaban.
      if (this.manualStatus !== 'invisible') this.patch(this.manualStatus, true);
    }
    this.resetIdleTimer();
  }

  private resetIdleTimer(): void {
    this.clearIdleTimer();
    // El ausente automático solo se aplica a un usuario en línea u ocupado: invisible y un ausente elegido se quedan.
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

  /** Cuenta atrás de lo que queda, segundo a segundo. Se mide contra el reloj: una pestaña dormida no lo alarga. */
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
    // No había nadie cuando terminó: se le dice al servidor que la elección acabó y que siguen ausentes.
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

/** `14:59`, `1:00:00` o, pasado un día, `2 d 23 h`. */
function remainingLabel(seconds: number): string {
  const two = (value: number): string => String(value).padStart(2, '0');
  const days = Math.floor(seconds / 86400);
  const hours = Math.floor((seconds % 86400) / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  if (days) return `${days} d ${hours} h`;
  return hours ? `${hours}:${two(minutes)}:${two(seconds % 60)}` : `${minutes}:${two(seconds % 60)}`;
}
