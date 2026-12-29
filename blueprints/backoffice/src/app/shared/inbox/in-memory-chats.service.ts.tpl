import { Injectable } from '@angular/core';

import { ago, clone, sampleDelay, sampleId } from '@shared/data/sample-delay';
import { chatShapes } from './thread-shape';
import { ChatsService, type ChatFile, type ChatMessage, type ChatStatus, type ChatSummary, type ChatThread, type SavedReply, type TeamMember } from './chats.service';

const TEAM: readonly TeamMember[] = [
  { id: 'u-admin', name: 'Administrador de ejemplo', role: 'Administrador', presence: 'online' },
  { id: 'u-2', name: 'Sofía Ramírez', role: 'Ventas', presence: 'online' },
  { id: 'u-3', name: 'Andrés Molina', role: 'Soporte', presence: 'away' },
  { id: 'u-4', name: 'Paula Vega', role: 'Logística', presence: 'busy' },
];

const SEED: readonly [string, string, ChatStatus, number, readonly [ChatMessage['from'], string, number][]][] = [
  ['Ana López', 'ana.lopez@ejemplo.com', 'open', 2, [['visitor', 'Hola, ¿tienen envío a domicilio?', 40], ['support', '<p>¡Hola, Ana! Sí, enviamos a todo el país en 2 o 3 días.</p>', 35], ['visitor', '¿Y cuánto cuesta el envío?', 6], ['visitor', 'Es para la lámpara de escritorio.', 5]]],
  ['Carlos Méndez', 'carlos.mendez@ejemplo.com', 'pending', 0, [['visitor', 'Ya hice la transferencia del pedido #1048.', 180], ['note', '<p>Revisar el comprobante con contabilidad.</p>', 170], ['support', '<p>Gracias, Carlos. Lo revisamos y te confirmamos hoy.</p>', 160]]],
  ['Lucía Herrera', 'lucia.herrera@ejemplo.com', 'open', 1, [['visitor', '¿La mochila urbana viene en otro color?', 15]]],
  ['Mateo Ríos', 'mateo.rios@ejemplo.com', 'resolved', 0, [['visitor', 'Me llegó todo perfecto, gracias.', 1500], ['support', '<p>¡Qué bueno, Mateo! Gracias por tu compra.</p>', 1490], ['event', 'resolved', 1480]]],
  ['Valeria Torres', 'valeria.torres@ejemplo.com', 'open', 0, [['visitor', '¿Puedo cambiar la variante de mi pedido?', 300], ['support', '<p>Claro, Valeria. ¿Qué variante necesitas?</p>', 290]]],
];

const REPLIES: SavedReply[] = [
  { id: 'r-1', title: 'Saludo', body: '<p>¡Hola, {{cliente}}! Gracias por escribir a {{marca}}. ¿En qué te ayudamos?</p>' },
  { id: 'r-2', title: 'Envíos', body: '<p>Enviamos a todo el país en 2 o 3 días hábiles. El costo depende de la zona.</p>' },
  { id: 'r-3', title: 'Comprobante recibido', body: '<p>Recibimos tu comprobante. Te confirmamos el pedido en cuanto lo revisemos.</p>' },
];

interface Conversation {
  thread: ChatThread;
  unread: number;
}

function sample(): Conversation[] {
  return SEED.map(([name, email, status, unread, messages], index) => ({
    unread,
    thread: {
      id: `c-${index + 1}`,
      name,
      email,
      verified: index % 2 === 0,
      status,
      photo: null,
      createdAt: ago(messages[0]![2] + 1),
      customerSince: index % 2 === 0 ? ago(60 * 24 * 90) : null,
      visitorReadAt: ago(messages.at(-1)![2]),
      orders: index === 1 ? [{ id: 'o-3', number: 1048, status: 'review', total: 79, createdAt: ago(200) }] : [],
      profile: index % 2 === 0 ? { name, phone: '+1 555 0100', address: 'Calle 1 #23', city: 'Ciudad Norte', region: 'Centro' } : null,
      messages: messages.map(([from, body, minutes], number) => ({
        id: index * 100 + number + 1,
        from,
        body,
        at: ago(minutes),
        ...(from === 'note' && { author: 'Sofía Ramírez', authorPhoto: null }),
      })),
    },
  }));
}

const preview = (message: ChatMessage): string => (message.from === 'event' ? 'Conversación resuelta' : message.body.replace(/<[^>]+>/g, '').slice(0, 120) || 'Archivo adjunto');

/**
 * El chat de ejemplo, en memoria: responder, dejar notas, mencionar, adjuntar, resolver y las respuestas guardadas
 * funcionan hasta recargar. Reemplázalo por `HttpChatsService` cuando tengas tu API.
 */
@Injectable()
export class InMemoryChatsService extends ChatsService {
  private conversations = sample();
  private saved = [...REPLIES];
  private readonly files = new Map<string, string>();
  private readonly listeners = new Set<() => void>();

  /** Cuántas conversaciones tienen mensajes sin leer, con su último mensaje: lo cuentan los avisos de ejemplo. */
  unreadThreads(): readonly { readonly id: string; readonly name: string; readonly preview: string; readonly at: string }[] {
    return this.conversations
      .filter((conversation) => conversation.unread > 0)
      .map(({ thread }) => ({ id: thread.id, name: thread.name, preview: preview(thread.messages.at(-1)!), at: thread.messages.at(-1)!.at }));
  }

  override async list(search: string): Promise<readonly ChatSummary[]> {
    await sampleDelay();
    const query = search.trim().toLowerCase();
    return this.conversations
      .filter(({ thread }) => !query || `${thread.name} ${thread.email}`.toLowerCase().includes(query))
      .map(({ thread, unread }) => {
        const last = thread.messages.filter((message) => message.from !== 'note').at(-1)!;
        return {
          id: thread.id,
          name: thread.name,
          email: thread.email,
          lastAt: last.at,
          preview: preview(last),
          from: last.from === 'visitor' ? 'visitor' : 'support',
          verified: thread.verified,
          status: thread.status,
          photo: thread.photo,
          unread,
          count: thread.messages.length,
          orders: thread.orders?.length ?? 0,
          shape: chatShapes(thread.messages),
        } satisfies ChatSummary;
      })
      .sort((a, b) => Date.parse(b.lastAt) - Date.parse(a.lastAt));
  }

  override async thread(id: string): Promise<ChatThread> {
    await sampleDelay();
    const conversation = this.find(id);
    if (conversation.unread) {
      conversation.unread = 0;
      this.notify();
    }
    return clone(conversation.thread);
  }

  override async reply(thread: string, body: string, kind: 'support' | 'note' = 'support', files: readonly string[] = [], replyTo?: number): Promise<ChatThread> {
    await sampleDelay(200);
    const conversation = this.find(thread);
    const quoted = replyTo ? conversation.thread.messages.find((message) => message.id === replyTo) : undefined;
    const message: ChatMessage = {
      id: Math.max(0, ...conversation.thread.messages.map((each) => each.id)) + 1,
      from: kind,
      body,
      at: new Date().toISOString(),
      ...(kind === 'note' && { author: 'Administrador de ejemplo', authorPhoto: null }),
      ...(quoted && { replyTo: { id: quoted.id, from: quoted.from, preview: preview(quoted) } }),
      ...(files.length && { files: files.map((path) => this.describe(path)) }),
    };
    conversation.thread = { ...conversation.thread, status: kind === 'support' && conversation.thread.status === 'resolved' ? 'open' : conversation.thread.status, messages: [...conversation.thread.messages, message] };
    this.notify();
    return clone(conversation.thread);
  }

  override async team(): Promise<readonly TeamMember[]> {
    await sampleDelay(150);
    return TEAM;
  }

  override async setStatus(thread: string, status: ChatStatus): Promise<ChatThread> {
    await sampleDelay(200);
    const conversation = this.find(thread);
    const event: ChatMessage = { id: Math.max(0, ...conversation.thread.messages.map((each) => each.id)) + 1, from: 'event', body: status === 'resolved' ? 'resolved' : status === 'pending' ? 'pending' : 'reopened', at: new Date().toISOString() };
    conversation.thread = { ...conversation.thread, status, messages: [...conversation.thread.messages, event] };
    this.notify();
    return clone(conversation.thread);
  }

  override async upload(_thread: string, file: File): Promise<ChatFile> {
    await sampleDelay(300);
    if (file.size > 5 * 1024 * 1024) throw new Error('El archivo pesa más de 5 MB.');
    const path = `sample/${sampleId('f')}/${file.name}`;
    this.files.set(path, URL.createObjectURL(file));
    return { path, name: file.name, type: file.type, size: file.size };
  }

  override async fileUrl(path: string): Promise<string> {
    return this.files.get(path) ?? '';
  }

  override async replies(): Promise<readonly SavedReply[]> {
    await sampleDelay(150);
    return [...this.saved];
  }

  override async saveReply(id: string | null, title: string, body: string): Promise<readonly SavedReply[]> {
    await sampleDelay(150);
    this.saved = id ? this.saved.map((reply) => (reply.id === id ? { id, title, body } : reply)) : [...this.saved, { id: sampleId('r'), title, body }];
    return [...this.saved];
  }

  override async deleteReply(id: string): Promise<readonly SavedReply[]> {
    await sampleDelay(150);
    this.saved = this.saved.filter((reply) => reply.id !== id);
    return [...this.saved];
  }

  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }

  private find(id: string): Conversation {
    const conversation = this.conversations.find((each) => each.thread.id === id);
    if (!conversation) throw new Error('Esa conversación ya no existe.');
    return conversation;
  }

  private describe(path: string): ChatFile {
    const name = path.split('/').at(-1) ?? 'archivo';
    return { path, name, type: /\.pdf$/i.test(name) ? 'application/pdf' : 'image/jpeg', size: 0 };
  }

  private notify(): void {
    for (const listener of this.listeners) listener();
  }
}
