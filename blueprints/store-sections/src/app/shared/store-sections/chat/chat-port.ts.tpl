import { InjectionToken, type Signal } from '@angular/core';

import type { StoreCustomer } from '../account/account-port';

export interface ChatFile {
  readonly path: string;
  readonly name: string;
  readonly type: string;
  readonly size: number;
}

export interface ChatMessage {
  readonly id: number;
  /** `event` es un suceso del historial: el visitante solo ve `resolved`. */
  readonly from: 'visitor' | 'support' | 'event';
  /** Lo del visitante es texto; lo de la tienda, HTML corto. */
  readonly body: string;
  readonly at: string;
  readonly files?: readonly ChatFile[];
  /** A qué mensaje responde. */
  readonly replyTo?: { readonly id: number; readonly from: 'visitor' | 'support'; readonly preview: string };
}

export interface ChatHistory {
  readonly id: string;
  readonly name: string;
  /** `pending` es que la tienda espera su respuesta. */
  readonly status: 'open' | 'pending' | 'resolved';
  readonly messages: readonly ChatMessage[];
}

/** La conversación de este navegador: su id y la llave que la abre. */
export interface ChatSession {
  readonly id: string;
  readonly token: string;
}

export const CHAT_FILE_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'];
export const MAX_CHAT_FILE_BYTES = 5 * 1024 * 1024;

/**
 * De dónde saca sus datos el chat de la tienda. La tienda pone los de verdad; la vista previa del backoffice, unos de
 * muestra: así las dos dibujan el mismo componente.
 */
export interface StoreChatPort {
  readonly customer: Signal<StoreCustomer | null | undefined>;
  /** Los colores de la tienda, como variables CSS. */
  readonly colors: Signal<Readonly<Record<string, string>>>;
  /** Lee la sesión; hasta entonces no se sabe si hay cuenta. */
  start(): Promise<void>;
  /** El nombre guardado de la cuenta, cuando Google no da uno. */
  savedName(): Promise<string>;
  /** La conversación de la cuenta, para seguirla desde otro dispositivo. */
  mine(): Promise<{ readonly id: string } | null>;
  begin(name: string, email: string, message: string): Promise<ChatHistory & { readonly token: string }>;
  /** Si la conversación se llenó, rechaza con un error de `code: 'THREAD_FULL'`: la siguiente empieza de cero. */
  send(session: ChatSession, message: string, files: readonly string[]): Promise<ChatHistory>;
  /** Si la conversación ya no existe, rechaza con `code: 'NOT_FOUND'`: se olvida y se empieza otra. */
  history(session: ChatSession): Promise<ChatHistory>;
  upload(session: ChatSession, file: File): Promise<string>;
  /** El enlace a un adjunto de esta conversación; con la sesión, para que tu backend compruebe que es suyo. */
  fileUrl(session: ChatSession, path: string): Promise<string | null>;
  watch(id: string, listener: () => void): Promise<() => void>;
  /** Ya se vio lo que escribió la tienda. */
  seen(session: ChatSession): Promise<void>;
  /** La conversación guardada en este navegador. */
  stored(): ChatSession | null;
  keep(session: ChatSession | null): void;
}

export const STORE_CHAT = new InjectionToken<StoreChatPort>('STORE_CHAT');
