import { TestBed } from '@angular/core/testing';

import { InMemoryProductsService } from '@shared/products/in-memory-products.service';
import { ProductsService } from '@shared/products/products.service';
import { InMemoryOrdersService } from './in-memory-orders.service';

describe('InMemoryOrdersService', () => {
  let orders: InMemoryOrdersService;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [InMemoryProductsService, { provide: ProductsService, useExisting: InMemoryProductsService }, InMemoryOrdersService],
    });
    orders = TestBed.inject(InMemoryOrdersService);
  });

  it('lists the orders of a state, a page at a time, with the counts of every state', async () => {
    const page = await orders.list('review', 0);
    expect(page.items.every((order) => order.status === 'review')).toBe(true);
    expect(page.summary?.review).toBe(page.inReview);
    expect((await orders.list('', 0)).items).toHaveLength(20);
  });

  it('approves an order in review, and tells whoever listens', async () => {
    const listener = vi.fn();
    orders.watchReceipts(listener);
    const [first] = (await orders.list('review', 0)).items;
    await orders.review(first!.id, true, '');
    expect((await orders.list('approved', 0)).items.some((order) => order.id === first!.id)).toBe(true);
    expect(listener).toHaveBeenCalled();
  });

  it('refuses to change an order that already changed', async () => {
    const [approved] = (await orders.list('approved', 0)).items;
    await expect(orders.cancel(approved!.id)).rejects.toThrow('Ese pedido ya cambió');
  });

  it('records a sale in the shop and takes the units from the catalogue', async () => {
    const products = TestBed.inject(InMemoryProductsService);
    await products.load();
    const order = await orders.sell('p-1', 'Única', 2, 10);
    expect(order).toMatchObject({ status: 'approved', channel: 'store', total: 20 });
    expect(products.products().find((product) => product.id === 'p-1')?.sizes[0]?.stock).toBe(22);
    await expect(orders.sell('p-6', 'Única', 1, 29)).rejects.toThrow('Ya no quedan esas unidades');
  });
});
