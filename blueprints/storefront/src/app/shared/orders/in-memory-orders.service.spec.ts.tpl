import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { AccountService } from '@shared/account/account.service';
import { CatalogSource } from '@shared/catalog/catalog.source';
import { InMemoryCatalogSource } from '@shared/catalog/in-memory-catalog.source';
import { InMemoryOrdersService } from './in-memory-orders.service';
import { OrdersService } from './orders.service';

describe('InMemoryOrdersService', () => {
  const details = { name: 'Ana López', phone: '+1 555 010 0123', region: 'Centro', city: 'Ciudad Norte', address: 'Calle 1 #23' };
  const customer = signal<{ id: string; email: string } | null>({ id: 'u1', email: 'ana@example.test' });

  const setup = () => {
    TestBed.configureTestingModule({
      providers: [
        { provide: AccountService, useValue: { customer } },
        { provide: CatalogSource, useClass: InMemoryCatalogSource },
        { provide: OrdersService, useClass: InMemoryOrdersService },
      ],
    });
    return { orders: TestBed.inject(OrdersService), catalog: TestBed.inject(CatalogSource) as InMemoryCatalogSource };
  };
  const stock = async (catalog: InMemoryCatalogSource) => (await catalog.cartProducts(['p-01']))[0]!.sizes[0]!;
  afterEach(() => {
    sessionStorage.clear();
    vi.useRealTimers();
    customer.set({ id: 'u1', email: 'ana@example.test' });
  });

  it('places the cart with the prices of the catalogue, takes the stock and keeps the address', async () => {
    const { orders, catalog } = setup();
    const before = await stock(catalog);
    const order = await orders.place(details, [{ productId: `p-01:${before.size}`, quantity: 2 }]);
    expect(order).toMatchObject({ status: 'pending', email: 'ana@example.test', number: 1001 });
    expect(order.total).toBe(order.items[0]!.unitPrice * 2);
    expect((await stock(catalog)).stock).toBe(before.stock - 2);
    expect(await orders.profile()).toEqual(details);
    expect(await orders.hint()).toEqual({ orders: 1, profile: true, addresses: 1 });
  });

  it('refuses an order the stock cannot cover, and one without a session', async () => {
    const { orders, catalog } = setup();
    const { size, stock: units } = await stock(catalog);
    await expect(orders.place(details, [{ productId: `p-01:${size}`, quantity: units + 1 }])).rejects.toThrow('No quedan suficientes');
    customer.set(null);
    await expect(orders.place(details, [{ productId: `p-01:${size}`, quantity: 1 }])).rejects.toThrow('Entra a tu cuenta');
  });

  it('gives the stock back when the customer cancels', async () => {
    const { orders, catalog } = setup();
    const before = await stock(catalog);
    const order = await orders.place(details, [{ productId: `p-01:${before.size}`, quantity: 1 }]);
    await expect(orders.cancel(order.id)).resolves.toMatchObject({ status: 'cancelled', cancelReason: 'customer' });
    expect((await stock(catalog)).stock).toBe(before.stock);
    await expect(orders.cancel(order.id)).rejects.toThrow('Eso ya cambió');
  });

  it('shows the receipt at once and lets the store approve it, telling who listens', async () => {
    vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:comprobante');
    const { orders, catalog } = setup();
    const order = await orders.place(details, [{ productId: `p-01:${(await stock(catalog)).size}`, quantity: 1 }]);
    const changed = vi.fn();
    orders.watch(changed);
    // La revisión de la tienda de ejemplo tarda unos segundos: el reloj se adelanta.
    vi.useFakeTimers({ toFake: ['setTimeout'] });
    const sending = orders.uploadReceipt(order.id, new File(['x'], 'pago.pdf', { type: 'application/pdf' }));
    await vi.runAllTimersAsync();
    const sent = await sending;
    expect(sent.status).toBe('review');
    await expect(orders.receiptUrl(sent.receiptPath!)).resolves.toBe('blob:comprobante');
    expect(changed).toHaveBeenCalled();
    vi.useRealTimers();
    expect((await orders.mine()).orders[0]!.status).toBe('approved');
  });

  it('keeps one default address and moves it when the default is deleted', async () => {
    const { orders } = setup();
    const [first] = await orders.saveAddress(details, null);
    const both = await orders.saveAddress({ ...details, city: 'Puerto Sur' }, null);
    expect(both.map((address) => address.isDefault)).toEqual([true, false]);
    const rest = await orders.deleteAddress(first!.id);
    expect(rest).toHaveLength(1);
    expect(rest[0]!.isDefault).toBe(true);
  });

  it('refuses a receipt that is not a photo or a PDF', async () => {
    await expect(setup().orders.uploadReceipt('x', new File(['x'], 'a.txt', { type: 'text/plain' }))).rejects.toThrow('una foto o un PDF');
  });
});
