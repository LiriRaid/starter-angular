import type { OrderStatus } from '@shared/orders/orders.service';

/** `note` es una nota interna: solo la ve el equipo. `event` es un suceso del historial (`resolved`, `reopened`, `pending`, `opened`). */
type ChatSender = 'visitor' | 'support' | 'note' | 'event';
export type ChatStatus = 'open' | 'pending' | 'resolved';

export interface ChatFile {
  readonly path: string;
  readonly name: string;
  readonly type: string;
  readonly size: number;
}

export interface ChatSummary {
  readonly id: string;
  readonly name: string;
  readonly email: string;
  readonly lastAt: string;
  readonly preview: string;
  readonly from: 'visitor' | 'support';
  readonly verified: boolean;
  readonly status: ChatStatus;
  /** La foto de perfil de quien escribe con su cuenta. */
  readonly photo: string | null;
  readonly unread: number;
  /** Cuántos mensajes tiene. */
  readonly count?: number;
  /** Cuántos pedidos tiene, para dibujar su tarjeta mientras llega el hilo. */
  readonly orders?: number;
  /** La forma de los últimos, sin su texto: con eso se dibuja el skeleton del hilo (`chatShapes` la calcula). */
  readonly shape?: readonly MessageShape[];
}

export interface MessageShape {
  readonly from: ChatSender;
  readonly kind: 'text' | 'image' | 'file' | 'event';
  readonly lines: number;
  /** La forma de cada párrafo: el largo de sus palabras en centésimas de em (`"310 420"`). Sin ella se dibujan `lines` renglones parejos. */
  readonly text?: readonly string[];
  /** En una nota, la forma del nombre de quien la escribió. */
  readonly author?: string;
  readonly quote: boolean;
  readonly at: string;
}

interface ChatReply {
  readonly id: number;
  readonly from: ChatSender;
  readonly preview: string;
}

export interface TeamMember {
  readonly id: string;
  readonly name: string;
  readonly avatarUrl?: string | null;
  readonly role?: string | null;
  readonly presence?: 'online' | 'away' | 'busy' | 'invisible';
}

export interface ChatMessage {
  /** Quién escribió una nota y su foto; las notas antiguas no lo guardaban. */
  readonly author?: string;
  readonly authorPhoto?: string | null;
  readonly id: number;
  readonly from: ChatSender;
  /** A qué mensaje responde. */
  readonly replyTo?: ChatReply;
  /** Lo del visitante es texto; lo del equipo, el HTML corto del editor. */
  readonly body: string;
  readonly at: string;
  readonly files?: readonly ChatFile[];
}

export interface ChatThread {
  readonly id: string;
  readonly name: string;
  readonly email: string;
  /** Escribió con su cuenta: el correo es suyo. */
  readonly verified: boolean;
  readonly status: ChatStatus;
  readonly photo: string | null;
  readonly messages: readonly ChatMessage[];
  readonly createdAt: string;
  readonly customerSince?: string | null;
  /** Hasta cuándo leyó quien escribe: lo nuestro anterior a esto ya lo vio. */
  readonly visitorReadAt?: string | null;
  readonly orders: readonly { readonly id: string; readonly number: number; readonly status: OrderStatus; readonly total: number; readonly createdAt?: string }[];
  readonly profile: { readonly name: string; readonly phone: string; readonly address: string; readonly city: string; readonly region: string } | null;
}

export interface SavedReply {
  readonly id: string;
  readonly title: string;
  readonly body: string;
}


/**
 * El chat web: las conversaciones con su hilo entero, las notas del equipo, los adjuntos y las respuestas guardadas.
 * Por defecto, `InMemoryChatsService` (en `provideSampleData()`); para tu backend, `HttpChatsService`:
 * `{ provide: ChatsService, useClass: HttpChatsService }` en `app.config.ts`.
 */
export abstract class ChatsService {
  abstract list(search: string): Promise<readonly ChatSummary[]>;
  abstract thread(id: string): Promise<ChatThread>;
  abstract reply(thread: string, body: string, kind?: 'support' | 'note', files?: readonly string[], replyTo?: number, mentions?: readonly string[]): Promise<ChatThread>;
  /** A quién se puede mencionar en una nota. */
  abstract team(): Promise<readonly TeamMember[]>;
  /** Resuelta se cierra para el cliente; si vuelve a escribir, se reabre esta misma. */
  abstract setStatus(thread: string, status: ChatStatus): Promise<ChatThread>;
  abstract upload(thread: string, file: File): Promise<ChatFile>;
  /** El enlace a un adjunto. */
  abstract fileUrl(path: string): Promise<string>;
  abstract replies(): Promise<readonly SavedReply[]>;
  abstract saveReply(id: string | null, title: string, body: string): Promise<readonly SavedReply[]>;
  abstract deleteReply(id: string): Promise<readonly SavedReply[]>;
  /** Llegó o salió un mensaje; devuelve cómo dejar de escuchar. */
  abstract watch(listener: () => void): () => void;
}
