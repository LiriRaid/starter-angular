import { Injectable } from '@angular/core';

import { apiFetch, apiRequest } from '@core/http/api-request';
import { InboxService, type MailDraft, type MailFile, type MailInbox, type MailThread } from './inbox.service';
import { keepPhoto } from './keep-photo';

const MESSAGES: Readonly<Record<string, string>> = {
  FORBIDDEN: 'No tienes permiso para esta acción del buzón.',
  INVALID_MAIL: 'Revisa el asunto y el mensaje.',
  BODY_TOO_LARGE: 'El archivo pesa más de 5 MB.',
  UNSUPPORTED_MEDIA_TYPE: 'Solo fotos o PDF.',
  INVALID_IMAGE: 'El archivo no es una foto ni un PDF válido.',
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

  override async upload(file: File): Promise<MailFile> {
    const response = await apiFetch('/api/messages/files', {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'content-type': file.type, 'x-file-name': encodeURIComponent(file.name) },
      body: file,
      signal: AbortSignal.timeout(60000),
    }).catch(() => null);
    const data = (await response?.json().catch(() => undefined)) as (MailFile & { error?: { code?: string } }) | undefined;
    if (!response?.ok || !data) throw new Error(MESSAGES[data?.error?.code ?? ''] ?? 'No se pudo subir el archivo.');
    return data;
  }

  /** Conecta aquí tu canal en tiempo real y llama a cada `listener` cuando llegue, se lea o salga un correo. */
  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }
}
