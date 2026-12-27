import { TestBed } from '@angular/core/testing';

import { InMemoryOrdersService } from '@shared/orders/in-memory-orders.service';
import { OrdersService } from '@shared/orders/orders.service';
import { InMemoryChatsService } from './in-memory-chats.service';
import { InMemoryPendingSource, SAMPLE_UNREAD_MAIL, type SampleUnreadMail } from './in-memory-pending.source';

const MAIL: SampleUnreadMail = {
  unreadThreads: () => [1, 2].map((n) => ({ email: `c${n}@ejemplo.com`, name: `Cliente ${n}`, subject: 'Mi pedido', at: '2026-12-24T10:00:00Z' })),
  watch: () => () => undefined,
};

describe('InMemoryPendingSource', () => {
  let source: InMemoryPendingSource;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [{ provide: OrdersService, useClass: InMemoryOrdersService }, InMemoryChatsService, { provide: SAMPLE_UNREAD_MAIL, useValue: MAIL }, InMemoryPendingSource],
    });
    source = TestBed.inject(InMemoryPendingSource);
  });

  it('counts the orders in review, the unread mail and the unread chats', async () => {
    const pending = await source.fetch();
    expect(pending.orders).toBeGreaterThan(0);
    expect(pending.messages).toBe(2);
    expect(pending.chats).toBe(2);
    expect(pending.items.some((item) => item.kind === 'order' && item.status === 'review')).toBe(true);
  });

  it('changes when a chat is read, and tells whoever listens', async () => {
    const listener = vi.fn();
    source.watch(listener);
    await TestBed.inject(InMemoryChatsService).thread('c-1');
    expect(listener).toHaveBeenCalled();
    expect((await source.fetch()).chats).toBe(1);
  });

  it('leaves nothing unseen once the notices were looked at', async () => {
    await source.markSeen();
    expect((await source.fetch()).unseen).toBe(0);
  });
});
