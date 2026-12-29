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

  it('hace el pedido del carrito con los precios del catálogo, descuenta existencias y guarda la dirección', async () => {
    const { orders, catalog } = setup();
    const before = await stock(catalog);
    const order = await orders.place(details, [{ productId: `p-01:${before.size}`, quantity: 2 }]);
    expect(order).toMatchObject({ status: 'pending', email: 'ana@example.test', number: 1001 });
    expect(order.total).toBe(order.items[0]!.unitPrice * 2);
    expect((await stock(catalog)).stock).toBe(before.stock - 2);
    expect(await orders.profile()).toEqual(details);
    expect(await orders.hint()).toEqual({ orders: 1, profile: true, addresses: 1 });
  });

  it('rechaza un pedido que las existencias no cubran, y uno sin sesión', async () => {
    const { orders, catalog } = setup();
    const { size, stock: units } = await stock(catalog);
    await expect(orders.place(details, [{ productId: `p-01:${size}`, quantity: units + 1 }])).rejects.toThrow('No quedan suficientes');
    customer.set(null);
    await expect(orders.place(details, [{ productId: `p-01:${size}`, quantity: 1 }])).rejects.toThrow('Entra a tu cuenta');
  });

  it('devuelve las existencias cuando el cliente cancela', async () => {
    const { orders, catalog } = setup();
    const before = await stock(catalog);
    const order = await orders.place(details, [{ productId: `p-01:${before.size}`, quantity: 1 }]);
    await expect(orders.cancel(order.id)).resolves.toMatchObject({ status: 'cancelled', cancelReason: 'customer' });
    expect((await stock(catalog)).stock).toBe(before.stock);
    await expect(orders.cancel(order.id)).rejects.toThrow('Eso ya cambió');
  });

  it('muestra el comprobante al momento y deja que la tienda lo apruebe, avisando a quien escucha', async () => {
    vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:comprobante');
    const { orders, catalog } = setup();
    const order = await orders.place(details, [{ productId: `p-01:${(await stock(catalog)).size}`, quantity: 1 }]);
    const changed = vi.fn();
    orders.watch(changed);
    // La revisión de la tienda de ejemplo tarda unos segundos: el reloj se adelanta.
    vi.useFakeTimers({ toFake: ['setTimeout'] });
    const sending = orders.uploadReceipt(order.id, new File(['x'], 'pago.pdf', { type: 'application/pdf' }));
    await vi.advanceTimersByTimeAsync(10_000);
    const sent = await sending;
    expect(sent.status).toBe('review');
    await expect(orders.receiptUrl(sent.receiptPath!)).resolves.toBe('blob:comprobante');
    expect(changed).toHaveBeenCalled();
    vi.useRealTimers();
    expect((await orders.mine()).orders[0]!.status).toBe('approved');
  });

  it('conserva una dirección principal y la pasa a otra cuando se elimina', async () => {
    const { orders } = setup();
    const [first] = await orders.saveAddress(details, null);
    const both = await orders.saveAddress({ ...details, city: 'Puerto Sur' }, null);
    expect(both.map((address) => address.isDefault)).toEqual([true, false]);
    const rest = await orders.deleteAddress(first!.id);
    expect(rest).toHaveLength(1);
    expect(rest[0]!.isDefault).toBe(true);
  });

  it('rechaza un comprobante que no sea una foto o un PDF', async () => {
    await expect(setup().orders.uploadReceipt('x', new File(['x'], 'a.txt', { type: 'text/plain' }))).rejects.toThrow('una foto o un PDF');
  });
});
