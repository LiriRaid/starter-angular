import { Injectable } from '@angular/core';

import type { PresenceTransport } from './presence.transport';
import type { PresenceChange, PresenceEvent, PresenceStatus, PresenceUser } from './presence.types';

/** Cada cuánto dice la pestaña «sigo aquí»; la base da por desconectado a quien calla 90 s. */
const BEAT_MS = 30_000;

interface Snapshot {
  readonly self: string;
  readonly remainingSeconds: number | null;
  readonly chosen?: PresenceStatus;
  readonly users: readonly PresenceUser[];
}

/**
 * La presencia contra tu API: `PUT /api/presence` guarda el estado y contesta `{ self, users, remainingSeconds?, chosen? }`;
 * la pestaña late cada 30 s y avisa al irse (`{ leave: true }`). Si tienes un canal en tiempo real, vuelve a pedir el estado cuando
 * otro cambie de estado (ver `connect`) y los demás lo ven al momento; sin canal, se enteran con el siguiente latido.
 */
@Injectable()
export class HttpPresenceTransport implements PresenceTransport {
  private listener: ((event: PresenceEvent) => void) | null = null;
  private leave: (() => void) | null = null;
  private beat: ReturnType<typeof setInterval> | undefined;
  private changes = 0;
  /** Los cambios salen de uno en uno: dos a la vez podrían llegar al revés. */
  private sending: Promise<void> = Promise.resolve();

  /** La pestaña se cierra o se va a otra dirección: quien mira la ve irse ya, sin esperar a que deje de latir. */
  private readonly onPageHide = (): void => {
    void fetch('/api/presence', { method: 'PUT', credentials: 'same-origin', keepalive: true, headers: { 'content-type': 'application/json' }, body: JSON.stringify({ leave: true }) }).catch(() => undefined);
  };
  /** La página volvió tal como estaba (atrás del navegador): recupera su sitio. */
  private readonly onPageShow = (event: PageTransitionEvent): void => {
    if (event.persisted) void this.exchange({ resume: true });
  };

  connect(listener: (event: PresenceEvent) => void): void {
    this.listener = listener;
    // Conecta aquí tu canal en tiempo real: `this.leave = canal.on('presence', () => void this.exchange({}))`.
    this.beat = setInterval(() => void this.exchange({}), BEAT_MS);
    window.addEventListener('pagehide', this.onPageHide);
    window.addEventListener('pageshow', this.onPageShow);
    void this.exchange({ resume: true });
  }

  send(change: PresenceChange): void {
    const sent = ++this.changes;
    const body = { status: change.status, auto: change.auto ?? false, durationMinutes: change.durationMinutes ?? null };
    this.sending = this.sending.then(() => this.exchange(body, sent));
  }

  disconnect(): void {
    this.listener = null;
    clearInterval(this.beat);
    window.removeEventListener('pagehide', this.onPageHide);
    window.removeEventListener('pageshow', this.onPageShow);
    this.leave?.();
    this.leave = null;
  }

  private async exchange(body: object, changes = this.changes): Promise<void> {
    const listener = this.listener;
    if (!listener) return;
    try {
      const response = await fetch('/api/presence', { method: 'PUT', credentials: 'same-origin', cache: 'no-store', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body), signal: AbortSignal.timeout(10000) });
      if (!response.ok) return;
      const snapshot = (await response.json()) as Snapshot;
      // Lo pedido antes de un cambio propio ya está viejo.
      if (listener !== this.listener || changes !== this.changes) return;
      listener({ type: 'welcome', userId: snapshot.self });
      listener({ type: 'snapshot', users: snapshot.users, ...(snapshot.remainingSeconds ? { timerRemainingSeconds: snapshot.remainingSeconds } : {}), ...(snapshot.chosen ? { chosenStatus: snapshot.chosen } : {}) });
    } catch {
      // Sin conexión: el siguiente latido lo vuelve a intentar.
    }
  }
}
