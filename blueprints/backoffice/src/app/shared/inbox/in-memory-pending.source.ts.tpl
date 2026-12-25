import { Injectable, inject } from '@angular/core';

import { ago } from '@shared/data/sample-delay';
import { sampleImage } from '@shared/data/sample-image';
import { OrdersService, type AdminOrder } from '@shared/orders/orders.service';
import { InMemoryChatsService } from './in-memory-chats.service';
import { InMemoryInboxService } from './in-memory-inbox.service';
import { PendingSource, type Pending, type PendingItem } from './pending.source';

const LIKES: readonly PendingItem[] = [
  { kind: 'like', key: 'p-3:hoy', title: 'Auriculares inalámbricos', detail: 'Me gusta de hoy', likes: 4, image: sampleImage(90, 'Auriculares'), at: ago(90) },
  { kind: 'like', key: 'p-1:hoy', title: 'Taza de cerámica', detail: 'Me gusta de hoy', likes: 2, image: sampleImage(0, 'Taza'), at: ago(200) },
];

const money = (amount: number): string => amount.toLocaleString('es', { style: 'currency', currency: 'USD' });

/**
 * Los avisos de ejemplo: salen de los pedidos, chats y correos de ejemplo, así que aprobar un pedido o leer un chat
 * cambia la campana y las cifras del menú. Reemplázalo por `HttpPendingSource` cuando tengas tu API.
 */
@Injectable()
export class InMemoryPendingSource extends PendingSource {
  private readonly orders = inject(OrdersService);
  private readonly chats = inject(InMemoryChatsService, { optional: true });
  private readonly inbox = inject(InMemoryInboxService, { optional: true });
  private seenAt = 0;

  override async fetch(): Promise<Pending> {
    const [review, unpaid] = await Promise.all([this.orders.list('review', 0), this.orders.list('pending', 0)]);
    const order = (item: AdminOrder, status: 'review' | 'pending'): PendingItem => ({
      kind: 'order',
      key: item.id,
      status,
      title: status === 'review' ? `Comprobante del pedido #${item.number}` : `Pedido nuevo #${item.number}`,
      detail: `${item.name} · ${money(item.total)}`,
      at: item.receiptUploadedAt ?? item.createdAt,
    });
    const items: PendingItem[] = [
      ...review.items.map((item) => order(item, 'review')),
      ...unpaid.items.slice(0, 3).map((item) => order(item, 'pending')),
      ...(this.inbox?.unreadThreads() ?? []).map((mail) => ({ kind: 'message' as const, key: mail.email, title: mail.name, detail: mail.subject, at: mail.at })),
      ...(this.chats?.unreadThreads() ?? []).map((chat) => ({ kind: 'chat' as const, key: chat.id, title: chat.name, detail: chat.preview, at: chat.at })),
    ].sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
    return {
      orders: review.inReview,
      messages: this.inbox?.unreadThreads().length ?? 0,
      chats: this.chats?.unreadThreads().length ?? 0,
      unseen: items.filter((item) => Date.parse(item.at) > this.seenAt).length,
      items,
      history: [...items, ...LIKES],
    };
  }

  override async markSeen(): Promise<void> {
    this.seenAt = Date.now();
  }

  override watch(listener: () => void): () => void {
    const stops = [this.orders.watchReceipts(listener), this.chats?.watch(listener), this.inbox?.watch(listener)];
    return () => stops.forEach((stop) => stop?.());
  }
}
