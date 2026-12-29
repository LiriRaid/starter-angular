import { NO_FILTERS } from '@shared/store-sections/store-products';
import { InMemoryCatalogSource } from './in-memory-catalog.source';

describe('InMemoryCatalogSource', () => {
  const page = { ...NO_FILTERS, page: 0, pageSize: 50 };

  it('filtra y pagina el catálogo de ejemplo como lo haría una API', async () => {
    const catalog = new InMemoryCatalogSource();
    const all = await catalog.search(page);
    expect(all.total).toBe(all.items.length);
    const home = await catalog.search({ ...page, category: 'Hogar' });
    expect(home.items.length).toBeGreaterThan(0);
    expect(home.items.every((product) => product.category === 'Hogar')).toBe(true);
    expect((await catalog.search({ ...page, pageSize: 2 })).items).toHaveLength(2);
  });

  it('encuentra un producto por su dirección o su id', async () => {
    const catalog = new InMemoryCatalogSource();
    const [first] = (await catalog.search(page)).items;
    await expect(catalog.product(first!.slug!)).resolves.toMatchObject({ id: first!.id });
    await expect(catalog.product(first!.id)).resolves.toMatchObject({ slug: first!.slug });
    await expect(catalog.product('no-existe')).resolves.toBeNull();
  });

  it('cuenta los me gusta y descuenta existencias, rechazando un pedido que no cubran', async () => {
    const catalog = new InMemoryCatalogSource();
    const [product] = await catalog.cartProducts(['p-01']);
    const variant = product!.sizes[0]!;
    const likes = (await catalog.product('p-01'))!.likes;
    await expect(catalog.like('p-01', true)).resolves.toBe(likes + 1);
    expect(catalog.takeStock([{ productId: 'p-01', size: variant.size, quantity: variant.stock + 1 }])).toMatch(/No quedan suficientes/);
    expect(catalog.takeStock([{ productId: 'p-01', size: variant.size, quantity: 1 }])).toBeNull();
    expect((await catalog.cartProducts(['p-01']))[0]!.sizes[0]!.stock).toBe(variant.stock - 1);
    catalog.returnStock([{ productId: 'p-01', size: variant.size, quantity: 1 }]);
    expect((await catalog.cartProducts(['p-01']))[0]!.sizes[0]!.stock).toBe(variant.stock);
  });
});
