import { Injectable } from '@angular/core';

import { clone, sampleDelay, sampleId } from '@shared/data/sample-delay';
import { escapeHtml } from '@shared/utils/escape-html';
import type { ChatMessage } from '@shared/store-sections/chat/chat-port';
import { ChatService, type ChatHistory, type ChatSession } from './chat.service';

/** Cuánto tarda la tienda de ejemplo en contestar. */
const REPLY_MS = 2500;

interface Thread extends ChatHistory {
  readonly token: string;
}

/**
 * El chat de ejemplo: guarda la conversación en la memoria de la página y la tienda contesta sola al rato, como lo haría
 * tu equipo desde Conversaciones del backoffice. Los archivos se ven en este navegador. Conecta el tuyo con
 * `HttpChatService` en `data.providers.ts`.
 */
@Injectable()
export class InMemoryChatService extends ChatService {
  private readonly threads = new Map<string, Thread>();
  private readonly files = new Map<string, string>();
  private readonly listeners = new Map<string, Set<() => void>>();
  private next = 1;

  override async mine(): Promise<{ readonly id: string } | null> {
    return null;
  }

  override async start(name: string, _email: string, message: string): Promise<ChatHistory & { readonly token: string }> {
    await sampleDelay();
    const thread: Thread = { id: sampleId('chat'), token: sampleId('llave'), name, status: 'open', messages: [] };
    this.threads.set(thread.id, thread);
    this.add(thread.id, 'visitor', message, []);
    this.replyLater(thread.id, `¡Hola, ${escapeHtml(name.split(' ')[0] ?? name)}! Gracias por escribirnos. Esta es una respuesta de ejemplo: conecta tu chat para que conteste tu equipo.`);
    return clone({ ...this.thread(thread.id), token: thread.token });
  }

  override async send(session: ChatSession, message: string, files: readonly string[] = []): Promise<ChatHistory> {
    await sampleDelay(250);
    this.open(session);
    this.add(session.id, 'visitor', message, files);
    this.replyLater(session.id, 'Recibido. Te respondemos por aquí en cuanto podamos.');
    return clone(this.thread(session.id));
  }

  override async seen(): Promise<void> {
    return undefined;
  }

  override async history(session: ChatSession): Promise<ChatHistory> {
    await sampleDelay(150);
    this.open(session);
    return clone(this.thread(session.id));
  }

  override async upload(session: ChatSession, file: File): Promise<string> {
    await sampleDelay(400);
    this.open(session);
    const path = `${session.id}/${sampleId('archivo')}/${file.name}`;
    this.files.set(path, URL.createObjectURL(file));
    return path;
  }

  override async fileUrl(_session: ChatSession, path: string): Promise<string | null> {
    return this.files.get(path) ?? null;
  }

  override async watch(id: string, listener: () => void): Promise<() => void> {
    const set = this.listeners.get(id) ?? new Set();
    set.add(listener);
    this.listeners.set(id, set);
    return () => set.delete(listener);
  }

  /** Una conversación de otra pestaña o de antes de recargar ya no está: se empieza otra. */
  private open(session: ChatSession): void {
    if (this.threads.get(session.id)?.token !== session.token) throw Object.assign(new Error('Esta conversación ya no está disponible.'), { code: 'NOT_FOUND' });
  }

  private thread(id: string): ChatHistory {
    const { token: _token, ...history } = this.threads.get(id)!;
    return history;
  }

  private add(id: string, from: 'visitor' | 'support', body: string, files: readonly string[]): void {
    const thread = this.threads.get(id)!;
    const message: ChatMessage = {
      id: this.next++,
      from,
      body,
      at: new Date().toISOString(),
      ...(files.length && { files: files.map((path) => ({ path, name: path.split('/').at(-1) ?? 'archivo', type: '', size: 0 })) }),
    };
    this.threads.set(id, { ...thread, status: from === 'visitor' ? 'pending' : 'open', messages: [...thread.messages, message] });
  }

  private replyLater(id: string, body: string): void {
    setTimeout(() => {
      if (!this.threads.has(id)) return;
      this.add(id, 'support', `<p>${body}</p>`, []);
      for (const listener of this.listeners.get(id) ?? []) listener();
    }, REPLY_MS);
  }
}
