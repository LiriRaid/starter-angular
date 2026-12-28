export interface PendingItem {
  /** `mention` es que alguien del equipo te nombró en la nota de una conversación; `session`, una entrada a la cuenta desde otro equipo. */
  readonly kind: 'order' | 'message' | 'chat' | 'mention' | 'mail-mention' | 'like' | 'session';
  /** De un «me gusta»: la foto del producto y cuántos van ese día. */
  readonly image?: string;
  readonly likes?: number;
  /** El pedido o la dirección de la conversación. */
  readonly key: string;
  /** En qué lista está el pedido: por revisar o, recién entrado, sin pagar. */
  readonly status?: 'review' | 'pending';
  readonly title: string;
  readonly detail: string;
  readonly at: string;
}

/** `null` en una cifra: esa persona no tiene permiso para verla. */
export interface Pending {
  readonly orders: number | null;
  readonly messages: number | null;
  /** Conversaciones del chat web con mensajes sin leer. */
  readonly chats?: number | null;
  /** Lo llegado después de la última vez que se miraron los avisos. */
  readonly unseen?: number;
  readonly items: readonly PendingItem[];
  /** La semana de avisos de la campana, también los ya atendidos. */
  readonly history?: readonly PendingItem[];
}

/**
 * De dónde salen los avisos de la campana y las cifras del menú. Por defecto, `InMemoryPendingSource` los cuenta de los
 * pedidos, chats y correos de ejemplo; para tu backend, `HttpPendingSource`:
 * `{ provide: PendingSource, useClass: HttpPendingSource }` en `app.config.ts`.
 */
export abstract class PendingSource {
  abstract fetch(): Promise<Pending>;
  /** Los avisos quedan vistos para esta persona. */
  abstract markSeen(): Promise<void>;
  /** Algo cambió (llegó un pedido, un mensaje…): se vuelve a pedir. Devuelve cómo dejar de escuchar. */
  abstract watch(listener: () => void): () => void;
}
