import { Injectable } from '@angular/core';

import { ago, clone, sampleDelay, sampleId } from '@shared/data/sample-delay';
import { mailShapes } from '../mail-shape';
import { InboxService, type MailDraft, type MailFile, type MailInbox, type MailMessage, type MailThread, type MailThreadSummary } from './inbox.service';

const PAGE_SIZE = 20;

const SEED: readonly [string, string, number, readonly [MailMessage['direction'], string, string, number, boolean?][]][] = [
  ['Lucía Herrera', 'lucia.herrera@ejemplo.com', 1, [['in', 'Factura de mi pedido', 'Hola, ¿me pueden enviar la factura del pedido #1047? Gracias.', 50]]],
  ['Proveedor Norte', 'ventas@proveedor-norte.ejemplo', 1, [['in', 'Nuevo catálogo de temporada', 'Les compartimos el catálogo actualizado con los precios de la nueva temporada.', 240]]],
  ['Carlos Méndez', 'carlos.mendez@ejemplo.com', 0, [['out', 'Tu pedido #1048 fue recibido', 'Recibimos tu pedido. Te avisaremos cuando confirmemos el pago.', 400, true], ['in', 'Re: Tu pedido #1048 fue recibido', 'Perfecto, ya envié el comprobante por el chat.', 380], ['note', 'Re: Tu pedido #1048 fue recibido', 'Pago confirmado por contabilidad.', 360]]],
  ['Diego Castillo', 'diego.castillo@ejemplo.com', 0, [['in', 'Consulta por mayoreo', '¿Tienen precio por mayoreo para 50 botellas térmicas?', 2900], ['out', 'Re: Consulta por mayoreo', 'Hola, Diego. Sí: a partir de 20 unidades hay un 15 % de descuento.', 2880]]],
];

interface Thread {
  thread: MailThread;
  unread: number;
}

function sample(): Thread[] {
  return SEED.map(([name, email, unread, messages], index) => ({
    unread,
    thread: {
      email,
      name,
      photo: null,
      contact: index === 2 ? { phone: '+1 555 0102', address: 'Avenida Principal 450', city: 'Valle Alto', region: 'Sur', since: ago(60 * 24 * 200) } : undefined,
      orders: index === 2 ? [{ id: 'o-3', number: 1048, status: 'review', total: 79, createdAt: ago(400) }] : [],
      messages: messages.map(([direction, subject, body, minutes, automatic], number) => ({
        id: index * 100 + number + 1,
        direction,
        subject,
        body,
        html: null,
        files: [],
        automatic: automatic ?? false,
        attachments: 0,
        at: ago(minutes),
        sentAt: direction === 'out' ? ago(minutes) : null,
        failed: false,
        author: direction === 'in' ? null : 'Administrador de ejemplo',
        authorPhoto: null,
        verified: true,
      })),
    },
  }));
}

/**
 * El buzón de ejemplo, en memoria: leer, responder, dejar notas y adjuntar funcionan hasta recargar; las respuestas no
 * salen por correo. Reemplázalo por `HttpInboxService` cuando tengas tu API.
 */
@Injectable()
export class InMemoryInboxService extends InboxService {
  private threads = sample();
  private readonly listeners = new Set<() => void>();

  /** Los hilos con correos sin leer: los cuentan los avisos de ejemplo. */
  unreadThreads(): readonly { readonly email: string; readonly name: string; readonly subject: string; readonly at: string }[] {
    return this.threads
      .filter((each) => each.unread > 0)
      .map(({ thread }) => ({ email: thread.email, name: thread.name, subject: thread.messages.at(-1)!.subject, at: thread.messages.at(-1)!.at }));
  }

  override async list(search: string, page = 0): Promise<MailInbox> {
    await sampleDelay();
    const query = search.trim().toLowerCase();
    const items: MailThreadSummary[] = this.threads
      .filter(({ thread }) => !query || `${thread.name} ${thread.email} ${thread.messages.map((message) => message.subject).join(' ')}`.toLowerCase().includes(query))
      .map(({ thread, unread }) => {
        const last = thread.messages.filter((message) => message.direction !== 'note').at(-1)!;
        return { email: thread.email, name: thread.name, subject: last.subject, snippet: last.body.slice(0, 140), direction: last.direction === 'out' ? 'out' : 'in', at: last.at, unread, photo: thread.photo, orders: thread.orders.length, shape: mailShapes(thread.messages) } satisfies MailThreadSummary;
      })
      .sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
    const messages = this.threads.flatMap(({ thread }) => thread.messages);
    return clone({
      items: items.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE),
      total: items.length,
      summary: {
        unread: this.threads.filter((each) => each.unread > 0).length,
        conversations: this.threads.length,
        received: messages.filter((message) => message.direction === 'in').length,
        sent: messages.filter((message) => message.direction === 'out').length,
      },
    });
  }

  override async thread(email: string): Promise<MailThread> {
    await sampleDelay();
    return clone(this.find(email).thread);
  }

  override async markRead(email: string): Promise<void> {
    await sampleDelay(100);
    const thread = this.find(email);
    if (!thread.unread) return;
    thread.unread = 0;
    this.notify();
  }

  override async reply(email: string, draft: MailDraft): Promise<MailThread> {
    await sampleDelay(250);
    if (!draft.body.trim() && !draft.files?.length) throw new Error('Revisa el asunto y el mensaje.');
    const thread = this.find(email);
    const note = draft.kind === 'note';
    const message: MailMessage = {
      id: Math.max(0, ...thread.thread.messages.map((each) => each.id)) + 1,
      direction: note ? 'note' : 'out',
      subject: draft.subject,
      body: draft.body,
      html: draft.html ?? null,
      files: draft.files ?? [],
      automatic: false,
      attachments: draft.files?.length ?? 0,
      at: new Date().toISOString(),
      sentAt: note ? null : new Date().toISOString(),
      failed: false,
      author: 'Administrador de ejemplo',
      authorPhoto: null,
      verified: true,
    };
    thread.thread = { ...thread.thread, messages: [...thread.thread.messages, message] };
    this.notify();
    return clone(thread.thread);
  }

  override async upload(file: File): Promise<MailFile> {
    await sampleDelay(300);
    if (file.size > 5 * 1024 * 1024) throw new Error('El archivo pesa más de 5 MB.');
    return { name: file.name, path: `sample/${sampleId('f')}/${file.name}`, type: file.type, size: file.size, url: URL.createObjectURL(file) };
  }

  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }

  private find(email: string): Thread {
    const thread = this.threads.find((each) => each.thread.email === email);
    if (!thread) throw new Error('Esa conversación ya no existe.');
    return thread;
  }

  private notify(): void {
    for (const listener of this.listeners) listener();
  }
}
