import { PLATFORM_ID, signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { By } from '@angular/platform-browser';

import { createSection } from '@shared/store-design/store-design';
import { STORE_PAGES } from './store-empty';
import { StoreAnimate } from './store-animate';
import { StoreShopSection } from './store-shop-section';
import { StoreShopMemory } from './store-shop-memory';
import { StoreProductCard } from './store-product-card';
import { productSearchResults } from './store-search';
import { STORE_CART_ADD, STORE_PRODUCTS, STORE_PRODUCT_LINK, STORE_PRODUCT_SEARCH, filterProducts, searchProducts, NO_FILTERS, type ProductQuery, type ProductSearch, type StoreProduct } from './store-products';

const product = (id: string, over: Partial<StoreProduct> = {}): StoreProduct => ({
  id,
  name: `Producto ${id}`,
  description: '',
  price: 250,
  brand: 'Zara',
  category: 'Mujer',
  type: 'Blusa',
  images: [`https://cdn.test/${id}.png`],
  featured: false,
  likes: 0,
  createdAt: `2026-12-${10 + Number(id)}T00:00:00Z`,
  sizes: [
    { size: 'S', stock: 0 },
    { size: 'M', stock: 2 },
  ],
  ...over,
});

describe('the store with filters', () => {
  const add = vi.fn();
  let fixture: ComponentFixture<StoreShopSection>;
  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const cards = (): HTMLElement[] => Array.from(element().querySelectorAll<HTMLElement>('.store-card'));
  const button = (label: string): HTMLButtonElement => element().querySelector<HTMLButtonElement>(`button[aria-label="${label}"]`)!;

  const render = async (products: readonly StoreProduct[] | null, search: ProductSearch | null = null, settled = true): Promise<void> => {
    add.mockClear();
    TestBed.configureTestingModule({
      imports: [StoreShopSection],
      providers: [
        { provide: STORE_PRODUCTS, useValue: signal(products) },
        { provide: STORE_CART_ADD, useValue: add },
        { provide: STORE_PRODUCT_SEARCH, useValue: search },
      ],
    });
    const section = createSection('shop', 'shop');
    fixture = TestBed.createComponent(StoreShopSection);
    fixture.componentRef.setInput('section', section);
    if (settled) await fixture.whenStable();
    else fixture.detectChanges();
  };

  it('shows the newest first, each with its stock, and adds the chosen size and quantity to the cart', async () => {
    await render([product('1'), product('2')]);
    expect(cards().map((card) => card.querySelector('h3')?.textContent)).toEqual(['Producto 2', 'Producto 1']);
    const card = cards()[0]!;
    expect(card.querySelector('.store-card-stock')?.textContent?.trim()).toBe('2 en stock');
    expect(card.querySelector<HTMLButtonElement>('.store-card-sizes button')?.disabled).toBe(true);
    button('Una más de Producto 2').click();
    await fixture.whenStable();
    button('Una más de Producto 2').click();
    await fixture.whenStable();
    expect(card.querySelector<HTMLInputElement>('input[type="number"]')?.value).toBe('2');
    button('Añadir Producto 2 al carrito').click();
    expect(add).toHaveBeenCalledWith('2', 'M', 2);
  });

  it('leads to the garment by the address made from its name, and by its id while it has none', async () => {
    const open = vi.fn();
    TestBed.configureTestingModule({ providers: [{ provide: STORE_PRODUCT_LINK, useValue: { href: (key: string) => `/product/${key}`, open } }] });
    await render([product('1'), product('2', { slug: 'vestido-frambuesa-con-lazo' })]);
    const links = Array.from(element().querySelectorAll<HTMLAnchorElement>('.store-card-name a'));
    expect(links.map((link) => link.getAttribute('href'))).toEqual(['/product/vestido-frambuesa-con-lazo', '/product/1']);
    links[0]!.click();
    expect(open).toHaveBeenCalledWith('vestido-frambuesa-con-lazo');
    expect(productSearchResults([product('2', { slug: 'vestido-frambuesa-con-lazo' })])[0]!.link).toBe('/product/vestido-frambuesa-con-lazo');
  });

  it('lists each filter in order, the sizes from smaller to bigger and only those with units', async () => {
    const sizes = (...names: string[]) => names.map((size) => ({ size, stock: size === 'XXS' ? 0 : 1 }));
    await render([product('1', { type: 'Vestidos', brand: 'Zara', sizes: sizes('XL', 'XXS', 'M') }), product('2', { type: 'Blusas', brand: 'Elowen', sizes: sizes('S', 'XS', '32', '8') }), product('3', { type: 'Conjuntos', sizes: sizes('L', 'Única', 'XXL') })]);
    const fields = (fixture.componentInstance as unknown as { filterFields(): readonly { key: string; options: readonly { label: string }[] }[] }).filterFields();
    const labels = (key: string) => fields.find((field) => field.key === key)?.options.map((option) => option.label);
    expect(labels('type')).toEqual(['Todas', 'Blusas', 'Conjuntos', 'Vestidos']);
    expect(labels('brand')).toEqual(['Todas', 'Elowen', 'Zara']);
    expect(labels('size')).toEqual(['Todas', 'XS', 'S', 'M', 'L', 'XL', 'XXL', '8', '32', 'Única']);
  });

  it('does not make the garments come in again over the page the server already painted', async () => {
    const page = searchProducts([product('1')], { ...NO_FILTERS, page: 0, pageSize: 36 });
    await render([], { cached: () => page, fetch: async () => page });
    expect(cards()).toHaveLength(1);
    expect(element().querySelector('__PREFIX__-store-product-card.store-enter')).toBeNull();
  });

  // Activar las 36 de una vez traba el teléfono: lo que manda el servidor se activa producto a producto, al acercarse.
  it('activates each garment the server drew on its own, as the visitor gets to it', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: PLATFORM_ID, useValue: 'server' }] });
    await render([product('1'), product('2'), product('3')]);
    expect(await fixture.getDeferBlocks()).toHaveLength(3);
    expect(cards()).toHaveLength(3);
  });

  // Dibujadas en el navegador no hay nada que activar, y por bloques la rejilla quedaba a medias un momento.
  it('draws the garments at once when the browser is the one drawing them', async () => {
    await render([product('1'), product('2'), product('3')]);
    expect(await fixture.getDeferBlocks()).toHaveLength(0);
    expect(cards()).toHaveLength(3);
  });

  // Al abrir cualquier página el API ya manda las más nuevas, que son las primeras de la Tienda: con eso cada tarjeta del
  // skeleton mide lo que va a medir el producto que llega.
  it('draws the outline with the names, brands and prices the API already told', async () => {
    const long = 'Un vestido de nombre tan largo que ocupa dos renglones';
    await render([product('1', { name: 'Blusa', brand: 'Zara', price: 100 }), product('2', { name: long, brand: null, price: 250 })], { cached: () => undefined, fetch: () => new Promise(() => undefined) }, false);
    const rows = Array.from(element().querySelectorAll('__PREFIX__-store-product-card[data-sk-row]'));
    const text = (row: Element, part: string) => row.querySelector(part)?.textContent?.trim() ?? null;
    // Las más nuevas primero, y solo tantas como hay.
    expect(rows.map((row) => [text(row, '.store-card-name'), text(row, '.store-card-brand')])).toEqual([[long, null], ['Blusa', 'Zara']]);
    expect(element().querySelectorAll('[data-sk-row] img')).toHaveLength(0);
  });

  it('draws one page at most with what it knows, newest first', async () => {
    await render(Array.from({ length: 40 }, (_, index) => product(String(index + 1), { createdAt: `2026-12-01T00:${String(index).padStart(2, '0')}:00Z` })), { cached: () => undefined, fetch: () => new Promise(() => undefined) }, false);
    const names = Array.from(element().querySelectorAll('[data-sk-row] .store-card-name')).map((name) => name.textContent!.trim());
    expect([names.length, names[0], names[35]]).toEqual([36, 'Producto 40', 'Producto 5']);
  });

  it('keeps a written quantity within what is left', async () => {
    await render([product('1')]);
    const input = element().querySelector<HTMLInputElement>('.store-card input[type="number"]')!;
    input.value = '9';
    input.dispatchEvent(new Event('change'));
    await fixture.whenStable();
    expect(input.value).toBe('2');
  });

  it('says when a product has no units, and cannot add it', async () => {
    await render([product('1', { sizes: [{ size: 'M', stock: 0 }] })]);
    expect(element().querySelector('.store-card-stock')?.textContent?.trim()).toBe('Agotado');
    expect(button('Producto 1: no disponible').disabled).toBe(true);
  });

  it('remembers a like of this visitor', async () => {
    await render([product('1')]);
    button('Me gusta Producto 1').click();
    await fixture.whenStable();
    // Con su corazón ya puesto, el nombre del botón dice también cuántos van.
    expect(button('Me gusta Producto 1 (1)').getAttribute('aria-pressed')).toBe('true');
  });

  // 36 llena las filas de 2, 3, 4, 6 y 9 columnas: no hay que medir el ancho ni volver a pedir la página.
  it('pages the products by thirty-six', async () => {
    await render(Array.from({ length: 37 }, (_, index) => product(String(index + 1))));
    expect(cards()).toHaveLength(36);
    expect(element().querySelector('.sa-paginator')).not.toBeNull();
  });

  it('says when there are no products, never drawing samples in their place', async () => {
    await render([]);
    expect(cards()).toHaveLength(0);
    expect(element().textContent).toContain('Pronto habrá productos');
    expect(element().querySelector('a[href="/home"]')).not.toBeNull();
  });

  it('draws the outline of the cards while the first page is on its way', async () => {
    await render([], { cached: () => undefined, fetch: () => new Promise(() => undefined) }, false);
    // Una página entera: el footer queda fuera de la pantalla y no salta cuando llegan los productos.
    expect(element().querySelectorAll('.store-shop-skeleton > *')).toHaveLength(36);
    expect(element().querySelector('[role="status"]')?.textContent).toContain('Cargando productos');
    // El motor del panel: la tarjeta de siempre, con sus piezas tapadas por barras.
    expect(element().querySelector('.sa-skr-loading .store-shop-skeleton .store-card-photo[data-sk-dynamic]')).not.toBeNull();
    expect(element().querySelector('.store-shop-skeleton .store-card-name[data-sk-dynamic]')).not.toBeNull();
    // Con la forma de la tarjeta: marca, cantidad y botón por separado, no un solo bloque.
    for (const part of ['.store-card-brand', '.store-card-quantity', '.store-card-buy sa-button']) expect(element().querySelector(`.store-shop-skeleton ${part}[data-sk-dynamic]`)).not.toBeNull();
    expect(element().querySelector('.store-shop-skeleton .store-card-buy[data-sk-box]')).toBeNull();
    // Los filtros ya están en su sitio: no aparecen de golpe cuando llega la respuesta.
    expect(element().querySelectorAll('.store-shop-fields sa-select')).toHaveLength(4);
  });

  it('has one skeleton region around the skeleton and the garments that replace it', async () => {
    await render([], { cached: () => undefined, fetch: () => new Promise(() => undefined) }, false);
    expect(element().querySelectorAll('.sa-skr')).toHaveLength(1);
    expect(element().querySelector('.sa-skr .store-shop-skeleton')).not.toBeNull();
  });

  it('shows the garments that replace the skeleton in place, without making them come in again', async () => {
    await render([], { cached: () => undefined, fetch: async (query) => searchProducts([product('1')], query) });
    expect(cards()).toHaveLength(1);
    expect(element().querySelector('__PREFIX__-store-product-card.store-enter')).toBeNull();
  });

  it('does not make them come in again after a search that found nothing', async () => {
    await render([], { cached: () => undefined, fetch: async (query) => searchProducts(query.text === 'zzz' ? [] : [product('1')], query) });
    const applied = (fixture.componentInstance as unknown as { applied: { set(filters: object): void } }).applied;
    applied.set({ ...NO_FILTERS, text: 'zzz' });
    await fixture.whenStable();
    applied.set({ ...NO_FILTERS, text: 'producto' });
    await fixture.whenStable();
    expect(cards()).toHaveLength(1);
    expect(element().querySelector('__PREFIX__-store-product-card.store-enter')).toBeNull();
  });

  it('keeps the garments that arrive inside that same region', async () => {
    await render([product('1')]);
    expect(element().querySelectorAll('.sa-skr')).toHaveLength(1);
    expect(element().querySelector('.sa-skr .store-card-photo')).not.toBeNull();
    // Sin skeleton antes (ya estaban), entran subiendo.
    expect(element().querySelector('__PREFIX__-store-product-card.store-enter')).not.toBeNull();
  });

  it('puts the stock of a card on grey, so it shows over a white photo', async () => {
    await render([product('1')]);
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.store-card-stock[^{]*\{[^}]*background: color-mix\(in srgb, var\(--store-text\) 10%, var\(--store-card\)\)/);
  });

  it('asks the server once for one page and counts the rest without bringing it', async () => {
    const all = Array.from({ length: 41 }, (_, index) => product(String(index + 1)));
    const fetch = vi.fn(async (query: ProductQuery) => searchProducts(all, query));
    await render([], { cached: () => undefined, fetch });
    expect(fetch.mock.calls).toEqual([[{ ...NO_FILTERS, page: 0, pageSize: 36 }]]);
    expect(cards()).toHaveLength(36);
    expect(element().querySelector('.sa-paginator')?.textContent).toContain('41');
  });

  it('draws the page the server already sent without waiting for it', async () => {
    const sent = searchProducts([product('1')], { ...NO_FILTERS, page: 0, pageSize: 36 });
    // La petición no termina: se mira sin esperar a que la aplicación quede quieta.
    await render([], { cached: () => sent, fetch: () => new Promise(() => undefined) }, false);
    expect(cards()).toHaveLength(1);
  });

  it('keeps the empty store the server sent while the same page is asked again, with no loading text in between', async () => {
    const sent = searchProducts([], { ...NO_FILTERS, page: 0, pageSize: 36 });
    await render([], { cached: () => sent, fetch: () => new Promise(() => undefined) }, false);
    expect(element().textContent).toContain('Pronto habrá productos');
    expect(element().textContent).not.toContain('Cargando');
  });

  it('says when the server cannot be read, and tries again', async () => {
    const fetch = vi.fn().mockRejectedValueOnce(new Error('sin red')).mockResolvedValue(searchProducts([product('1')], { ...NO_FILTERS, page: 0, pageSize: 36 }));
    await render([], { cached: () => undefined, fetch });
    expect(element().textContent).toContain('No se pudieron cargar los productos');
    // Sin respuesta no hay opciones: no quedan filtros que solo digan «Todas».
    expect(element().querySelectorAll('.store-shop-fields sa-select')).toHaveLength(0);
    Array.from(element().querySelectorAll('button')).find((entry) => entry.textContent?.includes('Reintentar'))!.click();
    await fixture.whenStable();
    expect(cards()).toHaveLength(1);
  });

  it('shows sample products in the preview while there is no catalog', async () => {
    await render(null);
    expect(cards().length).toBeGreaterThan(0);
  });

  const page = (items: readonly StoreProduct[], pageNumber = 0) => searchProducts(items, { ...NO_FILTERS, page: pageNumber, pageSize: 36 });

  it('waits for the answer instead of saying the store is empty when a search with no results is cleared', async () => {
    let asked = 0;
    const fetch = (query: ProductQuery) => {
      if (query.category) return Promise.resolve(page([]));
      return ++asked === 1 ? Promise.resolve(page([product('1')])) : new Promise<never>(() => undefined);
    };
    await render([], { cached: () => undefined, fetch });
    fixture.componentInstance.set('category', 'Nada');
    await fixture.whenStable();
    expect(element().textContent).toContain('No hay productos con esos filtros.');
    fixture.componentInstance.clear();
    fixture.detectChanges();
    expect(element().textContent).not.toContain('Pronto habrá productos');
  });

  it('goes back to the last page when the one asked for no longer exists', async () => {
    const all = Array.from({ length: 37 }, (_, index) => product(String(index + 1)));
    const fetch = async (query: ProductQuery) => page(query.page ? all.slice(1) : all, query.page);
    await render([], { cached: () => undefined, fetch });
    Array.from(element().querySelectorAll<HTMLButtonElement>('.sa-paginator button')).find((entry) => entry.textContent?.trim() === '2')!.click();
    await fixture.whenStable();
    await fixture.whenStable();
    expect(cards()).toHaveLength(36);
  });

  it('sends the visitor of an empty store to where Inicio is today', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: STORE_PAGES, useValue: signal([{ id: 'home', name: 'Inicio', slug: 'portada' }]) }] });
    await render([]);
    expect(element().querySelector('a[href="/portada"]')).not.toBeNull();
  });

  it('comes back to the page, the filters and the garment the visitor left, without loading it twice', async () => {
    const all = Array.from({ length: 80 }, (_, index) => product(String(index + 1)));
    let answer = (): void => undefined;
    let held = false;
    // Al volver el servidor tarda: lo recordado se pinta antes, y la respuesta no lo vuelve a animar.
    const fetch = vi.fn((query: ProductQuery) =>
      held ? new Promise<ReturnType<typeof searchProducts>>((resolve) => (answer = () => resolve(searchProducts(all, query)))) : Promise.resolve(searchProducts(all, query)),
    );
    TestBed.configureTestingModule({ providers: [{ provide: STORE_PRODUCT_LINK, useValue: { href: (key: string) => `/product/${key}`, open: vi.fn() } }] });
    await render([], { cached: () => undefined, fetch });
    fixture.componentInstance.set('category', 'Mujer');
    await fixture.whenStable();
    Array.from(element().querySelectorAll<HTMLButtonElement>('.sa-paginator button')).find((entry) => entry.textContent?.trim() === '2')!.click();
    await fixture.whenStable();
    const opened = element().querySelectorAll<HTMLElement>('[data-product]')[3]!;
    const id = opened.dataset['product']!;
    opened.querySelector<HTMLAnchorElement>('.store-card-name a')!.click();
    // Un corazón en otro producto no la convierte en la que se abrió.
    element().querySelectorAll<HTMLElement>('[data-product]')[5]!.querySelector<HTMLButtonElement>('button[aria-label^="Me gusta"]')!.click();
    const section = fixture.componentInstance.section();
    fixture.destroy();
    held = true;

    const rect = HTMLElement.prototype.getBoundingClientRect;
    HTMLElement.prototype.getBoundingClientRect = function (this: HTMLElement) {
      return { top: this.dataset['product'] === id ? 1000 : 0, height: 0, bottom: 0, left: 0, right: 0, width: 0, x: 0, y: 0 } as DOMRect;
    };
    fixture = TestBed.createComponent(StoreShopSection);
    fixture.componentRef.setInput('section', section);
    // La Tienda dentro de algo que se desplaza, como el marco de la vista previa: solo eso se mueve.
    const frame = document.createElement('div');
    frame.style.overflowY = 'auto';
    Object.defineProperties(frame, { scrollHeight: { value: 2000 }, clientHeight: { value: 600 } });
    const moved = vi.fn();
    frame.scrollBy = moved;
    element().before(frame);
    frame.append(element());
    fixture.detectChanges();
    await new Promise((resolve) => setTimeout(resolve));
    expect(element().querySelector('.store-shop-skeleton')).toBeNull();
    expect(element().querySelector(`[data-product="${id}"]`)).not.toBeNull();
    expect(moved).toHaveBeenCalledWith({ top: 700, behavior: 'instant' });

    answer();
    await fixture.whenStable();
    expect(fetch.mock.calls.at(-1)![0]).toEqual({ ...NO_FILTERS, category: 'Mujer', page: 1, pageSize: 36 });
    expect(element().querySelector('__PREFIX__-store-product-card.store-enter')).toBeNull();
    expect(fixture.debugElement.query(By.directive(StoreAnimate)).injector.get(StoreAnimate).appStoreAnimate()).toBe('none');
    HTMLElement.prototype.getBoundingClientRect = rect;
    frame.remove();
  });

  it('changes the photo of a card the way its section says', async () => {
    await render([product('1')]);
    const card = () => fixture.debugElement.query(By.directive(StoreProductCard)).componentInstance as StoreProductCard;
    expect(createSection('shop', 'shop').settings['photoChange']).toBe('fade');
    fixture.componentRef.setInput('section', { ...createSection('shop', 'shop'), settings: { heading: 'x', photoChange: 'slide' } });
    await fixture.whenStable();
    expect(card().photoChange()).toBe('slide');
  });

  it('starts over once the visit is forgotten', async () => {
    const all = Array.from({ length: 80 }, (_, index) => product(String(index + 1)));
    const fetch = vi.fn(async (query: ProductQuery) => searchProducts(all, query));
    await render([], { cached: () => undefined, fetch });
    fixture.componentInstance.set('category', 'Mujer');
    await fixture.whenStable();
    const section = fixture.componentInstance.section();
    fixture.destroy();
    TestBed.inject(StoreShopMemory).forget();

    fixture = TestBed.createComponent(StoreShopSection);
    fixture.componentRef.setInput('section', section);
    await fixture.whenStable();
    expect(fetch.mock.calls.at(-1)![0]).toEqual({ ...NO_FILTERS, page: 0, pageSize: 36 });
  });

  it('pages what it filters, newest first, with the options of everything published', () => {
    const products = [product('1'), product('2', { category: 'Hombre' }), product('3')];
    const page = searchProducts(products, { ...NO_FILTERS, category: 'Mujer', page: 1, pageSize: 1 });
    expect(page.items.map((entry) => entry.id)).toEqual(['1']);
    expect(page.total).toBe(2);
    expect(page.options.category).toEqual(['Mujer', 'Hombre']);
  });

  it('filters by text without accents, category, type, brand and a size with units', () => {
    const products = [product('1'), product('2', { name: 'Pantalón', category: 'Hombre', type: 'Pantalón', brand: null, sizes: [{ size: 'L', stock: 0 }] })];
    const ids = (filters: Partial<typeof NO_FILTERS>) => filterProducts(products, { ...NO_FILTERS, ...filters }).map((entry) => entry.id);
    expect(ids({ text: 'pantalon' })).toEqual(['2']);
    expect(ids({ category: 'Mujer' })).toEqual(['1']);
    expect(ids({ type: 'Pantalón' })).toEqual(['2']);
    expect(ids({ brand: 'Zara' })).toEqual(['1']);
    expect(ids({ size: 'M' })).toEqual(['1']);
    expect(ids({ size: 'L' })).toEqual([]);
  });
});
