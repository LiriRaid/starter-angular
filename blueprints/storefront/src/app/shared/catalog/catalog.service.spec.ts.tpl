import { TransferState, makeStateKey } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { likeCount, type StoreLikes } from '@shared/store-sections/store-products';
import { CatalogSource } from './catalog.source';
import { CatalogService, LIKES_STORAGE_KEY, VISITOR_STORAGE_KEY } from './catalog.service';

type Answer = unknown | Error;
const answer = (value: Answer) => vi.fn(async () => {
  if (value instanceof Error) throw value;
  return value;
});

describe('CatalogService', () => {
  const setup = (answers: Partial<Record<'products' | 'search' | 'product' | 'like', Answer>> = {}) => {
    const source = {
      products: answer(answers.products ?? []),
      search: answer(answers.search ?? null),
      product: answer(answers.product ?? null),
      cartProducts: answer([]),
      like: answer(answers.like ?? null),
    };
    TestBed.configureTestingModule({ providers: [{ provide: CatalogSource, useValue: source }] });
    return { catalog: TestBed.inject(CatalogService), source };
  };
  afterEach(() => {
    localStorage.removeItem(LIKES_STORAGE_KEY);
    localStorage.removeItem(VISITOR_STORAGE_KEY);
  });

  it('carga los productos publicados', async () => {
    const { catalog, source } = setup({ products: [{ id: 'p' }] });
    await catalog.load();
    expect(source.products).toHaveBeenCalled();
    expect(catalog.products()).toEqual([{ id: 'p' }]);
  });

  it('queda vacío, sin ejemplos, cuando no se pueden leer', async () => {
    const { catalog } = setup({ products: new Error('offline') });
    await catalog.load();
    expect(catalog.products()).toEqual([]);
  });

  const query = { text: 'tot', category: 'Hogar', type: '', brand: '', size: 'M', page: 1, pageSize: 10 };
  const found = { items: [{ id: 'p' }], total: 11, options: { category: ['Hogar'], type: [], brand: [], size: ['M'] } };

  it('pide a la fuente una página filtrada', async () => {
    const { catalog, source } = setup({ search: found });
    expect(catalog.cached(query)).toBeUndefined();
    await expect(catalog.search(query)).resolves.toEqual(found);
    expect(source.search).toHaveBeenCalledWith(query);
  });

  it('usa una vez la página que envió el servidor, sin volver a pedirla', async () => {
    const { catalog, source } = setup({ search: found });
    TestBed.inject(TransferState).set(makeStateKey<typeof found>(`store-shop:${JSON.stringify(query)}`), found);
    expect(catalog.cached(query)).toEqual(found);
    await catalog.search(query);
    expect(source.search).not.toHaveBeenCalled();
    await catalog.search(query);
    expect(source.search).toHaveBeenCalledTimes(1);
  });

  it('olvida la página que envió el servidor cuando se pide otra', async () => {
    const { catalog } = setup({ search: found });
    TestBed.inject(TransferState).set(makeStateKey<typeof found>(`store-shop:${JSON.stringify(query)}`), found);
    await catalog.search(query);
    await catalog.search({ ...query, page: 2 });
    expect(catalog.cached(query)).toBeUndefined();
  });

  it('falla la búsqueda cuando no se puede leer la página, así la tienda lo dice', async () => {
    const { catalog } = setup({ search: new Error('offline') });
    await expect(catalog.search(query)).rejects.toThrow('No se pudieron leer los productos.');
  });

  it('lee un producto por su dirección o su id, y nada más', async () => {
    const { catalog, source } = setup({ product: { id: 'x', slug: 'taza-roja' } });
    await expect(catalog.product('taza-roja')).resolves.toEqual({ id: 'x', slug: 'taza-roja' });
    expect(source.product).toHaveBeenLastCalledWith('taza-roja');
    source.product.mockClear();
    await expect(catalog.product('../etc')).resolves.toBeNull();
    expect(source.product).not.toHaveBeenCalled();
  });

  it('muestra lo que envió el servidor de un producto sin pedirlo, y lo vuelve a leer la siguiente vez', async () => {
    const { catalog, source } = setup({ product: { id: 'x', price: 2 } });
    TestBed.inject(TransferState).set(makeStateKey<object>('store-product-taza'), { id: 'x', price: 1 });
    expect(catalog.cachedProduct('taza')).toEqual({ id: 'x', price: 1 });
    await expect(catalog.product('taza')).resolves.toEqual({ id: 'x', price: 1 });
    expect(source.product).not.toHaveBeenCalled();
    await expect(catalog.product('taza')).resolves.toEqual({ id: 'x', price: 2 });
    expect(catalog.cachedProduct('taza')).toBeUndefined();
  });

  // La ficha de un producto que ya se vio en una lista se pinta al instante, sin esqueleto ni salto.
  it('tiene a mano los productos que ya mostraron sus listas, por su dirección y por su id', async () => {
    const seen = { id: '7', slug: 'taza-roja', name: 'Taza roja' };
    const { catalog } = setup({ search: { items: [seen], total: 1, options: { category: [], type: [], brand: [], size: [] } } });
    expect(catalog.cachedProduct('taza-roja')).toBeUndefined();
    await catalog.search(query);
    expect([catalog.cachedProduct('taza-roja'), catalog.cachedProduct('7')]).toEqual([seen, seen]);
  });

  it('prefiere lo que mostró después una lista a lo que envió el servidor al dibujar la página', async () => {
    const newer = { id: '7', slug: 'taza', price: 2 };
    const { catalog } = setup({ search: { items: [newer], total: 1, options: { category: [], type: [], brand: [], size: [] } } });
    TestBed.inject(TransferState).set(makeStateKey<object>('store-product-taza'), { id: '7', slug: 'taza', price: 1 });
    await catalog.product('taza');
    await catalog.search(query);
    expect(catalog.cachedProduct('taza')).toEqual(newer);
  });

  const counting = (catalog: CatalogService): StoreLikes => ({ liked: catalog.liked, shift: catalog.likeShift, totals: catalog.likeTotals, toggle: () => undefined });

  it('muestra el total que responde la fuente, así una lectura posterior no suma dos veces el propio', async () => {
    const { catalog } = setup({ like: 4, search: { items: [{ id: 'p', likes: 6 }], total: 1 } });
    await catalog.toggleLike('p');
    expect(likeCount({ id: 'p', likes: 3 }, counting(catalog))).toBe(4);
    expect(likeCount({ id: 'p', likes: 4 }, counting(catalog))).toBe(4);
    await catalog.search(query);
    expect(likeCount({ id: 'p', likes: 3 }, counting(catalog))).toBe(6);
  });

  it('retira el número cuando la fuente no responde, sin dejar nunca el propio corazón sin uno', async () => {
    const { catalog } = setup({ like: new Error('offline') });
    await catalog.toggleLike('p');
    expect(likeCount({ id: 'p', likes: 3 }, counting(catalog))).toBe(3);
    expect(likeCount({ id: 'p' }, counting(catalog))).toBe(1);
  });

  it('recuerda un me gusta en este navegador y lo cuenta, y lo retira', async () => {
    const { catalog, source } = setup();
    await catalog.toggleLike('p');
    expect([...catalog.liked()]).toEqual(['p']);
    expect(localStorage.getItem(LIKES_STORAGE_KEY)).toBe('["p"]');
    await catalog.toggleLike('p');
    expect([...catalog.liked()]).toEqual([]);
    // El navegador se identifica siempre igual: tu backend cuenta uno por navegador y producto al día.
    const visitor = localStorage.getItem(VISITOR_STORAGE_KEY);
    expect(visitor).toMatch(/^[0-9a-f-]{36}$/);
    expect(source.like.mock.calls).toEqual([
      ['p', true, visitor],
      ['p', false, visitor],
    ]);
  });
});
