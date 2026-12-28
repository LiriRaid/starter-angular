import type { PresenceTransport } from './presence.transport';
import type { PresenceChange, PresenceEvent, PresenceStatus, PresenceUser } from './presence.types';

export interface InMemoryPresenceOptions {
  /** El id que este cliente recibe en el `welcome`. */
  readonly userId?: string;
  /** Otros usuarios que el "servidor" conoce, para ver presencia en las listas antes de tener backend. */
  readonly peers?: readonly PresenceUser[];
}

/**
 * Un transporte sin red: responde como lo haría un servidor. Envía la bienvenida y la
 * foto inicial al conectarse, devuelve cada cambio de este cliente como `update` y recuerda el
 * estado mientras la página vive. Los eventos se entregan de forma asíncrona, como en un socket.
 */
export class InMemoryPresenceTransport implements PresenceTransport {
  private listener: ((event: PresenceEvent) => void) | null = null;
  /** Cambia con cada conexión, así se descarta lo que iba camino de una ya cerrada. */
  private connection = 0;
  private status: PresenceStatus = 'online';
  private readonly userId: string;
  private readonly peers: PresenceUser[];

  constructor(options: InMemoryPresenceOptions = {}) {
    this.userId = options.userId ?? 'me';
    this.peers = [...(options.peers ?? [])];
  }

  connect(listener: (event: PresenceEvent) => void): void {
    this.listener = listener;
    this.connection += 1;
    this.deliver({ type: 'welcome', userId: this.userId });
    this.deliver({
      type: 'snapshot',
      users: [{ userId: this.userId, status: this.status }, ...this.peers],
    });
  }

  send(change: PresenceChange): void {
    if (!this.listener) return;
    this.status = change.status;
    const seconds = !change.auto && change.durationMinutes ? change.durationMinutes * 60 : 0;
    this.deliver({
      type: 'update',
      userId: this.userId,
      status: change.status,
      ...(seconds > 0 ? { timerRemainingSeconds: seconds } : {}),
    });
  }

  disconnect(): void {
    this.listener = null;
    this.connection += 1;
  }

  /** Entrega el cambio de otro usuario, como lo haría el servidor cuando alguien más cambia de estado. */
  simulatePeer(userId: string, status: PresenceStatus): void {
    this.deliver({ type: 'update', userId, status });
  }

  private deliver(event: PresenceEvent): void {
    const target = this.listener;
    const connection = this.connection;
    queueMicrotask(() => {
      if (target !== null && this.connection === connection) target(event);
    });
  }
}
