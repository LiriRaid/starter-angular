import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { StoreBrandView, brandPath } from './store-brand-view';
import { StoreProductView } from './store-product-view';
import { STORE_PRODUCTS, STORE_PRODUCT_SEARCH, type StoreProduct } from './store-products';

const garment = (id: string, name: string, brand: string | null): StoreProduct => ({
  id, name, brand, description: 'Cómodo.', price: 300, category: 'Mujer', type: 'Pantalones', images: [], featured: false, likes: 0, createdAt: '2026-12-23', sizes: [{ size: 'M', stock: 1 }],
});

describe('Página de una marca', () => {
  const render = async (brand: string, providers: unknown[]) => {
    TestBed.configureTestingModule({ providers: [provideRouter([]), ...(providers as never[])] });
    const fixture = TestBed.createComponent(StoreBrandView);
    fixture.componentRef.setInput('brand', brand);
    await fixture.whenStable();
    return { fixture, element: fixture.nativeElement as HTMLElement };
  };
  const catalog = { provide: STORE_PRODUCTS, useValue: signal([garment('a', 'Jeans azul', 'Panda'), garment('b', 'Blusa rosa', 'Lovito'), garment('c', 'Jeans gris', 'Panda')]) };

  it('muestra el nombre de la marca, cuántas prendas tiene y solo esas', async () => {
    const { element } = await render('Panda', [catalog]);
    expect(element.querySelector('h1')?.textContent?.trim()).toBe('Panda');
    expect(element.querySelector('.brand-count')?.textContent?.trim()).toBe('2 productos');
    expect(Array.from(element.querySelectorAll('__PREFIX__-store-product-card h3'), (title) => title.textContent?.trim()).sort()).toEqual(['Jeans azul', 'Jeans gris']);
  });

  it('lo dice cuando la marca no tiene nada a la venta, y lleva a la tienda', async () => {
    const { element, fixture } = await render('Elowen', [catalog]);
    const gone: string[] = [];
    fixture.componentInstance.go.subscribe((path) => gone.push(path));
    expect(element.textContent).toContain('Todavía no hay productos de Elowen');
    expect(element.querySelector('__PREFIX__-store-product-card')).toBeNull();
    element.querySelector<HTMLAnchorElement>('.brand-empty a')!.click();
    expect(gone).toEqual(['/store']);
  });

  it('mientras llega la marca dibuja las prendas que ya conoce, con su cuenta', async () => {
    const waiting = { cached: () => undefined, fetch: () => new Promise<never>(() => {}) };
    TestBed.configureTestingModule({ providers: [provideRouter([]), catalog, { provide: STORE_PRODUCT_SEARCH, useValue: waiting }] });
    const fixture = TestBed.createComponent(StoreBrandView);
    fixture.componentRef.setInput('brand', 'Panda');
    fixture.detectChanges();
    const element: HTMLElement = fixture.nativeElement;
    expect(element.querySelectorAll('__PREFIX__-store-product-card')).toHaveLength(2);
    expect(element.querySelector('.brand-count')?.textContent?.trim()).toBe('2 productos');
  });

  it('pide al servidor esa marca, doce cada vez', async () => {
    const items = Array.from({ length: 12 }, (_, index) => garment(`p${index}`, `Jeans ${index}`, 'Panda'));
    const fetch = vi.fn(async () => ({ items, total: 30, options: { category: [], type: [], brand: [], size: [] } }));
    const { element, fixture } = await render('Panda', [{ provide: STORE_PRODUCT_SEARCH, useValue: { cached: () => undefined, fetch } }]);
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element.querySelectorAll('__PREFIX__-store-product-card')).toHaveLength(12);
    });
    expect(fetch).toHaveBeenCalledWith({ text: '', category: '', type: '', brand: 'Panda', size: '', page: 0, pageSize: 12 });
    expect(element.querySelector('.brand-count')?.textContent?.trim()).toBe('30 productos');
    expect(element.querySelector('sa-paginator')).not.toBeNull();
  });

  it('deja los paréntesis fuera de la dirección, que el router lee como propios', () => {
    expect(brandPath("Levi's (Kids)")).toBe("/brand/Levi's%20%28Kids%29");
  });

  it('vuelve a la última página que hay cuando la pedida ya no existe, y dice cuántas hay', async () => {
    const items = Array.from({ length: 12 }, (_, index) => garment(`p${index}`, `Jeans ${index}`, 'Panda'));
    const options = { category: [], type: [], brand: [], size: [] };
    // Al pedir la segunda página ya se despublicó una: quedan doce y esa página no existe.
    const fetch = vi.fn(async ({ page }: { page: number }) => (page ? { items: [], total: 12, options } : { items, total: 13, options }));
    TestBed.configureTestingModule({ providers: [provideRouter([]), { provide: STORE_PRODUCT_SEARCH, useValue: { cached: () => undefined, fetch } }] });
    const fixture = TestBed.createComponent(StoreBrandView);
    const counted: number[] = [];
    fixture.componentInstance.counted.subscribe((total) => counted.push(total));
    fixture.componentRef.setInput('brand', 'Panda');
    const element: HTMLElement = fixture.nativeElement;
    const settled = (check: () => void) => vi.waitFor(async () => { await fixture.whenStable(); check(); });
    await settled(() => expect(element.querySelector('sa-paginator')).not.toBeNull());
    expect(counted[0]).toBe(13);
    Array.from(element.querySelectorAll<HTMLButtonElement>('sa-paginator button')).find((button) => button.textContent?.trim() === '2')!.click();
    await settled(() => expect(fetch.mock.calls.map(([query]) => query.page)).toEqual([0, 1, 0]));
    await settled(() => expect(element.querySelectorAll('__PREFIX__-store-product-card')).toHaveLength(12));
  });

  it('deja que el cambio de página traiga la prenda, sin una segunda subida propia encima', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductView);
    fixture.componentRef.setInput('product', garment('a', 'Jeans azul', 'Panda'));
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('.product-info')).not.toBeNull();
    expect(element.querySelector('.product .store-enter')).toBeNull();
  });

  it('conserva la talla elegida cuando se vuelve a leer la misma prenda, y no con otra', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductView);
    const sized = (id: string, stock = 2) => ({ ...garment(id, 'Jeans azul', 'Panda'), sizes: [{ size: 'M', stock: 1 }, { size: 'L', stock }] });
    const show = async (product: StoreProduct) => {
      fixture.componentRef.setInput('product', product);
      await fixture.whenStable();
    };
    const element = fixture.nativeElement as HTMLElement;
    const size = () => element.querySelector('.product-sizes .product-label')?.textContent?.trim();
    await show(sized('a'));
    Array.from(element.querySelectorAll<HTMLButtonElement>('.product-sizes button')).find((button) => button.textContent?.trim() === 'L')!.click();
    await show(sized('a'));
    expect(size()).toBe('Variante L');
    // Si esa variante ya se agotó, vuelve a la primera con unidades.
    await show(sized('a', 0));
    expect(size()).toBe('Variante M');
    await show(sized('b'));
    expect(size()).toBe('Variante M');
  });

  it('no hace entrar otra vez las prendas que sustituyen a su marcador de carga', async () => {
    const items = [garment('a', 'Jeans azul', 'Panda')];
    const options = { category: [], type: [], brand: [], size: [] };
    const { element, fixture } = await render('Panda', [{ provide: STORE_PRODUCT_SEARCH, useValue: { cached: () => undefined, fetch: async () => ({ items, total: 1, options }) } }]);
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element.querySelector('__PREFIX__-store-product-card h3')).not.toBeNull();
    });
    expect(element.querySelector('__PREFIX__-store-product-card.store-enter')).toBeNull();
  });

  it('muestra las prendas de la marca en la región que dibujó su marcador', async () => {
    const { element } = await render('Panda', [catalog]);
    expect(element.querySelector('.sa-skr .store-card-photo')).not.toBeNull();
    expect(element.querySelector('.sa-skr .sa-skr')).toBeNull();
  });

  it('muestra las sugerencias de una prenda en la región que dibujó su marcador', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductView);
    fixture.componentRef.setInput('product', garment('a', 'Jeans azul', 'Panda'));
    fixture.componentRef.setInput('related', [garment('b', 'Jeans gris', 'Panda')]);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('.sa-skr .product-related .store-card-photo')).not.toBeNull();
    expect(element.querySelector('.sa-skr .sa-skr')).toBeNull();
  });

  it('es adonde lleva la marca en la página de una prenda', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductView);
    fixture.componentRef.setInput('product', garment('a', 'Jeans azul', 'Ropa & Co'));
    await fixture.whenStable();
    const gone: string[] = [];
    fixture.componentInstance.go.subscribe((path) => gone.push(path));
    const link = (fixture.nativeElement as HTMLElement).querySelector<HTMLAnchorElement>('a.product-brand')!;
    expect(link.textContent?.trim()).toBe('Ropa & Co');
    expect(link.getAttribute('href')).toBe('/brand/Ropa%20%26%20Co');
    link.click();
    expect(gone).toEqual([brandPath('Ropa & Co')]);
  });
});
