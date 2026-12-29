import type { OrderStatus } from '@shared/orders/orders.service';

export interface MailThreadSummary {
  readonly email: string;
  readonly name: string;
  readonly subject: string;
  readonly snippet: string;
  readonly direction: 'in' | 'out';
  readonly at: string;
  readonly unread: number;
  readonly photo?: string | null;
  /** Cuántos pedidos tiene, para dibujarlos mientras llega el hilo. */
  readonly orders?: number;
  /** La forma de los últimos correos, sin su texto: con eso se dibuja el skeleton del hilo (`mailShapes` la calcula). */
  readonly shape?: readonly MailShape[];
}

export interface MailShape {
  readonly from: 'in' | 'out' | 'note';
  readonly kind: 'text' | 'design';
  readonly lines: number;
  /** La forma de cada párrafo: el largo de sus palabras en centésimas de em (`"310 420"`); `''` es un renglón en blanco. Sin ella se dibujan `lines` renglones parejos. */
  readonly text?: readonly string[];
  readonly subject?: string;
  /** La forma del nombre de quien respondió o escribió la nota. */
  readonly author?: string;
  /** Un correo de pedido, que sale solo. */
  readonly automatic?: boolean;
  readonly files: number;
  readonly at: string;
}

export interface MailInbox {
  readonly items: readonly MailThreadSummary[];
  readonly total: number;
  readonly summary: { readonly unread: number; readonly conversations: number; readonly received: number; readonly sent: number };
}

export interface MailFile {
  readonly name: string;
  readonly path: string;
  readonly type: string;
  readonly size: number;
  readonly url: string | null;
}

export interface MailMessage {
  readonly id: number;
  /** `note` es una nota interna: solo la ve el equipo. */
  readonly direction: 'in' | 'out' | 'note';
  /** El diseño con el que salió, si se guardó. */
  readonly html?: string | null;
  readonly files?: readonly MailFile[];
  /** Un correo de pedido, que sale solo. */
  readonly automatic: boolean;
  readonly subject: string;
  readonly body: string;
  readonly attachments: number;
  readonly at: string;
  readonly sentAt: string | null;
  readonly failed: boolean;
  /** Quién respondió o escribió la nota desde el backoffice. */
  readonly author: string | null;
  /** La foto de quien escribió una nota. */
  readonly authorPhoto?: string | null;
  /** Falso en un correo recibido cuyo dominio no confirmó que el remitente sea quien dice. */
  readonly verified: boolean;
}

export interface MailThread {
  readonly photo?: string | null;
  /** Los datos de su cuenta en la tienda, si tiene. */
  readonly contact?: { readonly phone?: string; readonly address?: string; readonly city?: string; readonly region?: string; readonly since?: string };
  readonly email: string;
  readonly name: string;
  readonly messages: readonly MailMessage[];
  readonly orders: readonly { readonly id: string; readonly number: number; readonly status: OrderStatus; readonly total: number; readonly createdAt?: string }[];
}

/** Lo que se manda desde el Buzón: una respuesta (sale por correo) o una nota para el equipo. */
export interface MailDraft {
  readonly subject: string;
  readonly body: string;
  readonly html?: string;
  readonly files?: readonly MailFile[];
  readonly kind?: 'reply' | 'note';
  readonly mentions?: readonly string[];
}

/**
 * El buzón de correo del negocio: los hilos por remitente, marcar leído, responder (o dejar una nota) y los adjuntos.
 * Por defecto, `InMemoryInboxService` (en `provideSampleData()`); para tu backend, `HttpInboxService`:
 * `{ provide: InboxService, useClass: HttpInboxService }` en `app.config.ts`.
 */
export abstract class InboxService {
  abstract list(search: string, page?: number): Promise<MailInbox>;
  abstract thread(email: string): Promise<MailThread>;
  abstract markRead(email: string): Promise<void>;
  abstract reply(email: string, draft: MailDraft): Promise<MailThread>;
  abstract upload(file: File): Promise<MailFile>;
  /** Algo cambió en el buzón (llegó, se leyó o salió un correo); devuelve cómo dejar de escuchar. */
  abstract watch(listener: () => void): () => void;
}
