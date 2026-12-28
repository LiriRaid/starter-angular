import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { ATTACHMENT_MESSAGES, uploadAttachment } from '@shared/inbox/attachment-upload';
import { InboxService, type MailDraft, type MailFile, type MailInbox, type MailThread } from './inbox.service';
import { keepPhoto } from '@shared/inbox/keep-photo';

const MESSAGES: Readonly<Record<string, string>> = {
  FORBIDDEN: 'No tienes permiso para esta acción del buzón.',
  INVALID_MAIL: 'Revisa el asunto y el mensaje.',
  ...ATTACHMENT_MESSAGES,
};

/**
 * El buzón contra tu API (recibir correo pide un proveedor: Email Routing, SendGrid Inbound, Postmark…). Endpoints que
 * espera: `GET /api/messages?search=&page=` → `MailInbox`; `GET /api/messages?thread=` → `MailThread`; `PUT /api/messages`
 * con `{ email, read: true }` o con el borrador; `POST /api/messages/files` con el archivo.
 */
@Injectable()
export class HttpInboxService extends InboxService {
  private readonly listeners = new Set<() => void>();

  override async list(search: string, page = 0): Promise<MailInbox> {
    const inbox = await apiRequest<MailInbox>(`/api/messages?search=${encodeURIComponent(search)}&page=${page}`, { messages: MESSAGES });
    return { ...inbox, items: inbox.items.map(keepPhoto) };
  }

  override async thread(email: string): Promise<MailThread> {
    return keepPhoto(await apiRequest<MailThread>(`/api/messages?thread=${encodeURIComponent(email)}`, { messages: MESSAGES }));
  }

  override async markRead(email: string): Promise<void> {
    await apiRequest('/api/messages', { method: 'PUT', body: { email, read: true }, messages: MESSAGES });
  }

  override async reply(email: string, draft: MailDraft): Promise<MailThread> {
    return keepPhoto(await apiRequest<MailThread>('/api/messages', { method: 'PUT', body: { email, ...draft }, messages: MESSAGES }));
  }

  override upload(file: File): Promise<MailFile> {
    return uploadAttachment('/api/messages/files', file, (_status, code) => MESSAGES[code] ?? 'No se pudo subir el archivo.');
  }

  /** Conecta aquí tu canal en tiempo real y llama a cada `listener` cuando llegue, se lea o salga un correo. */
  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }
}
