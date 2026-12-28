import { TestBed } from '@angular/core/testing';

import { HttpOrdersService } from './http-orders.service';
import { OrdersService } from './orders.service';

describe('HttpOrdersService', () => {
  const reply = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
  let fetch: ReturnType<typeof vi.fn>;

  beforeEach(() => {
    fetch = vi.fn(async () => reply({ id: 'o1' }));
    vi.stubGlobal('fetch', fetch);
    TestBed.configureTestingModule({ providers: [{ provide: OrdersService, useClass: HttpOrdersService }] });
  });
  afterEach(() => vi.unstubAllGlobals());

  it('envía las líneas del carrito separadas en producto, variante y cantidad; nunca un precio', async () => {
    const details = { name: 'Ana', phone: '1', region: 'Centro', city: 'Norte', address: 'Calle 1' };
    await TestBed.inject(OrdersService).place(details, [{ productId: 'p1:S', quantity: 2 }]);
    const [url, init] = fetch.mock.calls[0]!;
    expect(url).toBe('/api/me/orders');
    expect(JSON.parse((init as RequestInit).body as string)).toEqual({ details, items: [{ productId: 'p1', size: 'S', quantity: 2 }] });
  });

  it.each([
    ['TOO_MANY_OPEN', 'demasiados pedidos abiertos'],
    ['OUT_OF_STOCK', 'No quedan suficientes unidades'],
    ['UNAUTHORIZED', 'Entra a tu cuenta'],
  ])('explica %s con palabras que entiende el cliente', async (code, words) => {
    fetch.mockResolvedValueOnce(reply({ error: { code } }, 409));
    await expect(TestBed.inject(OrdersService).cancel('o1')).rejects.toThrow(words);
  });
});
