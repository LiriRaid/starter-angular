import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { ATTACHMENT_MESSAGES, uploadAttachment } from './attachment-upload';
import { ChatsService, type ChatFile, type ChatStatus, type ChatSummary, type ChatThread, type SavedReply, type TeamMember } from './chats.service';
import { keepPhoto } from './keep-photo';

const MESSAGES: Readonly<Record<string, string>> = {
  FORBIDDEN: 'No tienes permiso para esta acción del chat.',
  INVALID_CHAT: 'Revisa el mensaje: está vacío o es demasiado largo.',
  CHAT_LIMIT: 'Se llegó al tope de esta conversación o de archivos. Inténtalo en unos minutos.',
  ...ATTACHMENT_MESSAGES,
};

/**
 * El chat contra tu API. Endpoints que espera (cámbialos por los tuyos): `GET /api/chats?search=` → `ChatSummary[]`;
 * `GET /api/chats?thread=` → `ChatThread`; `PUT /api/chats` con `{ thread, body, kind, files, replyTo?, mentions? }` o
 * `{ thread, status }`; `GET /api/chats/team`; `POST /api/chats/files?thread=` con el archivo; `GET /api/chats/files?path=`
 * → `{ url }`; `GET|PUT|DELETE /api/chats/replies`.
 */
@Injectable()
export class HttpChatsService extends ChatsService {
  private readonly listeners = new Set<() => void>();

  override async list(search: string): Promise<readonly ChatSummary[]> {
    return (await apiRequest<readonly ChatSummary[]>(`/api/chats?search=${encodeURIComponent(search)}`, { messages: MESSAGES })).map(keepPhoto);
  }

  override async thread(id: string): Promise<ChatThread> {
    return keepPhoto(await apiRequest<ChatThread>(`/api/chats?thread=${encodeURIComponent(id)}`, { messages: MESSAGES }));
  }

  override async reply(thread: string, body: string, kind: 'support' | 'note' = 'support', files: readonly string[] = [], replyTo?: number, mentions: readonly string[] = []): Promise<ChatThread> {
    const change = { thread, body, kind, files, ...(replyTo && { replyTo }), ...(mentions.length && { mentions }) };
    return keepPhoto(await apiRequest<ChatThread>('/api/chats', { method: 'PUT', body: change, messages: MESSAGES }));
  }

  override team(): Promise<readonly TeamMember[]> {
    return apiRequest('/api/chats/team', { messages: MESSAGES });
  }

  override async setStatus(thread: string, status: ChatStatus): Promise<ChatThread> {
    return keepPhoto(await apiRequest<ChatThread>('/api/chats', { method: 'PUT', body: { thread, status }, messages: MESSAGES }));
  }

  override upload(thread: string, file: File): Promise<ChatFile> {
    return uploadAttachment(`/api/chats/files?thread=${encodeURIComponent(thread)}`, file, (_status, code) => MESSAGES[code] ?? 'No se pudo subir el archivo.');
  }

  override async fileUrl(path: string): Promise<string> {
    return (await apiRequest<{ url: string }>(`/api/chats/files?path=${encodeURIComponent(path)}`, { messages: MESSAGES })).url;
  }

  override replies(): Promise<readonly SavedReply[]> {
    return apiRequest('/api/chats/replies', { messages: MESSAGES });
  }

  override saveReply(id: string | null, title: string, body: string): Promise<readonly SavedReply[]> {
    return apiRequest('/api/chats/replies', { method: 'PUT', body: { id, title, body }, messages: MESSAGES });
  }

  override deleteReply(id: string): Promise<readonly SavedReply[]> {
    return apiRequest(`/api/chats/replies?id=${encodeURIComponent(id)}`, { method: 'DELETE', messages: MESSAGES });
  }

  /** Conecta aquí tu canal en tiempo real y llama a cada `listener` cuando llegue o salga un mensaje. */
  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }
}
