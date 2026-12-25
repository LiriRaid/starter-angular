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
 * → el hilo con su `token`; `POST /api/chat/:id/messages` con `{ token, message, files }`; `GET /api/chat/:id?token=`;
 * `POST /api/chat/:id/seen` con `{ token }`; `POST /api/chat/:id/files?token=` con el archivo en `file` → `{ path }`;
 * `GET /api/chat/file?path=` → `{ url }`.
 */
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
    return apiRequest<ChatHistory>(`/api/chat/${session.id}?token=${encodeURIComponent(session.token)}`, { messages: MESSAGES });
  }

  override async upload(session: ChatSession, file: File): Promise<string> {
    const form = new FormData();
    form.append('file', file);
    const { path } = await apiRequest<{ path: string }>(`/api/chat/${session.id}/files?token=${encodeURIComponent(session.token)}`, { method: 'POST', body: form, timeout: 60000, messages: MESSAGES });
    return path;
  }

  override async fileUrl(path: string): Promise<string | null> {
    return (await apiRequest<{ url: string | null }>(`/api/chat/file?path=${encodeURIComponent(path)}`).catch(() => ({ url: null }))).url;
  }

  override async watch(_id: string, listener: () => void): Promise<() => void> {
    const timer = setInterval(listener, WATCH_EVERY_MS);
    return () => clearInterval(timer);
  }
}
