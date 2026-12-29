import { InjectionToken } from '@angular/core';
import { InMemoryPresenceTransport } from './in-memory-presence.transport';
import type { PresenceChange, PresenceEvent } from './presence.types';

/**
 * Cómo habla la presencia con un servidor. `PresenceService` solo conoce este contrato, así que el formato
 * de red (WebSocket, Server-Sent Events, sondeo, un simulacro) es un transporte y nada más cambia.
 */
export interface PresenceTransport {
  /** Abre la conexión y entrega cada evento a `listener` hasta `disconnect()`. */
  connect(listener: (event: PresenceEvent) => void): void;
  /** Dice al servidor el estado de este cliente. Se descarta cuando no hay conexión. */
  send(change: PresenceChange): void;
  /** Cierra la conexión; después no se entrega nada. */
  disconnect(): void;
}

/**
 * El transporte en uso. Sin un proveedor propio es el de memoria, que se comporta como un
 * servidor y no necesita backend, así que el menú de estado funciona desde la primera ejecución.
 */
export const PRESENCE_TRANSPORT = new InjectionToken<PresenceTransport>('PRESENCE_TRANSPORT', {
  providedIn: 'root',
  factory: () => new InMemoryPresenceTransport(),
});
