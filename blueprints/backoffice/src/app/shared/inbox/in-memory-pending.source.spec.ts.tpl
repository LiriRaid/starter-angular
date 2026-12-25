import { TestBed } from '@angular/core/testing';

import { InMemoryOrdersService } from '@shared/orders/in-memory-orders.service';
import { OrdersService } from '@shared/orders/orders.service';
import { InMemoryChatsService } from './in-memory-chats.service';
import { InMemoryInboxService } from './in-memory-inbox.service';
import { InMemoryPendingSource } from './in-memory-pending.source';

describe('InMemoryPendingSource', () => {
  let source: InMemoryPendingSource;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [{ provide: OrdersService, useClass: InMemoryOrdersService }, InMemoryChatsService, InMemoryInboxService, InMemoryPendingSource],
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
