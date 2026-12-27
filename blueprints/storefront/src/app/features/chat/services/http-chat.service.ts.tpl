import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { ChatService, type ChatHistory, type ChatSession } from './chat.service';

const MESSAGES: Readonly<Record<string, string>> = {
  RATE_LIMITED: 'Hay demasiados mensajes en este momento. Espera unos minutos e inténtalo de nuevo.',
  THREAD_FULL: 'Esta conversación está llena. Empieza una nueva.',
  INVALID_DATA: 'Revisa tu nombre, tu correo y el mensaje.',
  NOT_FOUND: 'Esta conversación ya no está disponible.',
  CAPTCHA_FAILED: 'No pudimos comprobar que eres una persona. Inténtalo de nuevo.',
};

/** Cada cuánto se pregunta si hay mensajes nuevos, mientras no tengas avisos en vivo (WebSocket o eventos del servidor). */
const WATCH_EVERY_MS = 5000;

/**
 * El chat contra tu API; lo que llega lo contesta tu equipo desde Conversaciones del backoffice. Endpoints que espera
 * (cámbialos por los tuyos): `GET /api/chat/mine` → `{ id } | null`; `POST /api/chat` con `{ name, email, message, captcha? }`
 * → el hilo con su `token`; `POST /api/chat/:id/messages` con `{ token, message, files }`; `GET /api/chat/:id`;
 * `POST /api/chat/:id/seen` con `{ token }`; `POST /api/chat/:id/files` con el archivo en `file` → `{ path }`;
 * `GET /api/chat/:id/file?path=` → `{ url }`.
 *
 * La llave de la conversación viaja en la cabecera `x-chat-token`, nunca en la dirección (quedaría en los registros). Tu
 * servidor la comprueba en cada llamada (con cuenta no llega: vale la sesión) y entrega un archivo solo si su ruta es de
 * esa conversación. Si tu API está en otro dominio, permite la cabecera en CORS.
 */
/** La llave de la conversación, si este navegador la tiene. */
const key = ({ token }: ChatSession): Record<string, string> => (token ? { 'x-chat-token': token } : {});

@Injectable()
export class HttpChatService extends ChatService {
  override mine(): Promise<{ readonly id: string } | null> {
    return apiRequest<{ readonly id: string } | null>('/api/chat/mine', { messages: MESSAGES });
  }

  override start(name: string, email: string, message: string, captcha?: string): Promise<ChatHistory & { readonly token: string }> {
    return apiRequest('/api/chat', { method: 'POST', body: { name, email, message, captcha }, messages: MESSAGES });
  }

  override send(session: ChatSession, message: string, files: readonly string[] = []): Promise<ChatHistory> {
    return apiRequest<ChatHistory>(`/api/chat/${session.id}/messages`, { method: 'POST', body: { token: session.token, message, files }, messages: MESSAGES });
  }

  override async seen(session: ChatSession): Promise<void> {
    await apiRequest(`/api/chat/${session.id}/seen`, { method: 'POST', body: { token: session.token }, messages: MESSAGES });
  }

  override history(session: ChatSession): Promise<ChatHistory> {
    return apiRequest<ChatHistory>(`/api/chat/${session.id}`, { headers: key(session), messages: MESSAGES });
  }

  override async upload(session: ChatSession, file: File): Promise<string> {
    const form = new FormData();
    form.append('file', file);
    const { path } = await apiRequest<{ path: string }>(`/api/chat/${session.id}/files`, { method: 'POST', headers: key(session), body: form, timeout: 60000, messages: MESSAGES });
    return path;
  }

  override async fileUrl(session: ChatSession, path: string): Promise<string | null> {
    return (await apiRequest<{ url: string | null }>(`/api/chat/${session.id}/file?path=${encodeURIComponent(path)}`, { headers: key(session) }).catch(() => ({ url: null }))).url;
  }

  override async watch(_id: string, listener: () => void): Promise<() => void> {
    const timer = setInterval(listener, WATCH_EVERY_MS);
    return () => clearInterval(timer);
  }
}
