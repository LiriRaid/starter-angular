import { Location } from '@angular/common';
import { Component, input } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';

import { CartService } from '@shared/cart/cart.service';
import { CatalogService } from '@shared/catalog/catalog.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { STORE_CART_ADD, STORE_LIKES, type StoreProduct } from '@shared/store-sections/store-products';
import { Product } from './product';
import { StoreShell } from '@shared/store-shell/store-shell';

/** La cabecera y el pie publicados no son de esta prueba. */
@Component({ selector: '__PREFIX__-store-shell', template: '<ng-content />' })
class Shell {
  readonly wide = input(false);
}

const item = (over: Partial<StoreProduct> = {}): StoreProduct => ({
  id: 'a', slug: 'blusa-cafe-a-rayas', name: 'Blusa café a rayas', description: 'Blusa de manga corta.', price: 350, brand: null, category: 'Mujer', type: 'Blusas',
  images: ['https://cdn.test/a.webp'], featured: false, likes: 0, sizes: [{ size: 'S', stock: 0 }, { size: 'M', stock: 1 }], ...over,
}) as StoreProduct;

describe('Product', () => {
  const add = vi.fn();
  const search = vi.fn(async () => ({ items: [item(), item({ id: 'b', name: 'Blusa azul' })], total: 2, options: { category: [], type: [], brand: [], size: [] } }));
  let found: StoreProduct | null;
  /** Lo que mandó el servidor (`undefined`: nada) y si la lectura en el navegador todavía no termina. */
  let sent: StoreProduct | null | undefined;
  let slow = false;

  beforeEach(async () => {
    add.mockClear();
    search.mockClear();
    found = item();
    sent = undefined;
    slow = false;
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        { provide: CatalogService, useValue: { product: () => (slow ? new Promise<never>(() => undefined) : Promise.resolve(found)), cachedProduct: () => sent, cached: () => undefined, search, liked: () => new Set<string>(), toggleLike: vi.fn() } },
        { provide: CartService, useValue: { add, open: () => false, count: () => 0 } },
        { provide: StorefrontService, useValue: { design: () => ({ sections: [], pages: [] }), look: () => ({ mode: 'light' }), setMode: vi.fn() } },
        { provide: STORE_CART_ADD, useValue: vi.fn() },
        { provide: STORE_LIKES, useValue: { liked: () => new Set<string>(), toggle: vi.fn() } },
      ],
    });
    TestBed.overrideComponent(Product, { remove: { imports: [StoreShell] }, add: { imports: [Shell] } });
  });

  const render = async () => {
    const fixture = TestBed.createComponent(Product);
    fixture.componentRef.setInput('id', 'a');
    await fixture.whenStable();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(fixture.nativeElement.textContent).not.toContain('Cargando');
    });
    return fixture.nativeElement as HTMLElement;
  };
  const button = (element: HTMLElement, text: string) => Array.from(element.querySelectorAll('button')).find((entry) => entry.textContent?.includes(text))!;

  it('shows the garment with its price, the first size that has stock and others to take', async () => {
    const element = await render();
    expect(element.querySelector('h1')?.textContent).toContain('Blusa café a rayas');
    expect(element.textContent).toContain('$ 350.00');
    expect(element.textContent).toContain('Variante M');
    expect(element.textContent).toContain('1 en stock');
    await vi.waitFor(() => expect(element.querySelector('.product-related')?.textContent).toContain('Blusa azul'));
    expect(element.querySelector('.product-related')?.textContent).not.toContain('Blusa café a rayas');
  });

  it('hands Google the price and the stock of the garment', async () => {
    await render();
    const data = JSON.parse(document.head.querySelector('script#store-product')!.textContent!);
    expect([data.name, data.offers.price, data.offers.availability]).toEqual(['Blusa café a rayas', 350, 'https://schema.org/InStock']);
  });

  it('takes the data of the garment away on leaving its page', async () => {
    await render();
    expect(document.head.querySelector('script#store-product')).not.toBeNull();
    // Al salir se destruye la ficha, vaya a donde vaya después.
    TestBed.resetTestingModule();
    expect(document.head.querySelector('script#store-product')).toBeNull();
  });

  it('ties each photo to its size: choosing one shows its photo, and pressing a photo marks its size', async () => {
    found = item({ images: ['https://cdn.test/s.webp', 'https://cdn.test/m.webp'], sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: 1 }] });
    const element = await render();
    const shown = () => element.querySelector('.product-photo')!.getAttribute('src');
    const chosen = () => element.querySelector('.product-sizes .is-selected')!.textContent!.trim();
    expect([chosen(), shown()!.includes('s.webp')]).toEqual(['S', true]);
    Array.from(element.querySelectorAll<HTMLButtonElement>('.product-sizes button')).find((entry) => entry.textContent?.trim() === 'M')!.click();
    await vi.waitFor(() => expect(shown()).toContain('m.webp'));
    element.querySelector<HTMLButtonElement>('.product-thumbs button')!.click();
    await vi.waitFor(() => expect(chosen()).toBe('S'));
    expect(shown()).toContain('s.webp');
  });

  it('adds the chosen size to the cart, and «Comprar ahora» also goes to the order', async () => {
    const element = await render();
    const go = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    button(element, 'Agregar al carrito').click();
    expect(add).toHaveBeenCalledWith('a:M', 1);
    button(element, 'Comprar ahora').click();
    expect(add).toHaveBeenCalledTimes(2);
    expect(go).toHaveBeenCalledWith('/shopping-cart/checkout');
  });

  it('opens by an old link with the id, and leaves the address made from the name', async () => {
    const replace = vi.spyOn(TestBed.inject(Location), 'replaceState');
    await render();
    expect(replace).toHaveBeenCalledWith('/product/blusa-cafe-a-rayas');
  });

  it('keeps the cart and the likes by the id when it is opened by its name', async () => {
    const fixture = TestBed.createComponent(Product);
    fixture.componentRef.setInput('id', 'blusa-cafe-a-rayas');
    const element = fixture.nativeElement as HTMLElement;
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element.querySelector('h1')).not.toBeNull();
    });
    button(element, 'Agregar al carrito').click();
    expect(add).toHaveBeenCalledWith('a:M', 1);
    element.querySelector<HTMLButtonElement>('.product-like')!.click();
    expect(TestBed.inject(CatalogService).toggleLike).toHaveBeenCalledWith('a');
  });

  // Al recargar, lo que mandó el servidor no se borra para volver a dibujarlo.
  it('keeps the page the server sent while the browser reads it again', () => {
    sent = item();
    slow = true;
    const fixture = TestBed.createComponent(Product);
    fixture.componentRef.setInput('id', 'blusa-cafe-a-rayas');
    fixture.detectChanges();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('h1')?.textContent).toContain('Blusa café a rayas');
    expect(element.querySelector('.sa-skr-loading .product')).toBeNull();
  });

  it('draws the shape of the page, with the skeleton, while there is nothing yet', () => {
    slow = true;
    const fixture = TestBed.createComponent(Product);
    fixture.componentRef.setInput('id', 'a');
    fixture.detectChanges();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('.sa-skr-loading h1[data-sk-dynamic]')).not.toBeNull();
    // La cantidad y el botón se dibujan cada uno con su forma, no como un solo bloque.
    for (const part of ['.product-quantity', '.product-buy sa-button']) expect(element.querySelector(`.sa-skr-loading ${part}[data-sk-dynamic]`)).not.toBeNull();
    expect(element.querySelector('.sa-skr-loading[inert]')).not.toBeNull();
  });

  it('does not look for suggestions again when the same garment is read from the server', async () => {
    sent = item();
    await render();
    await new Promise((resolve) => setTimeout(resolve));
    // Una vez las de su tipo y otra las últimas, porque con las suyas no alcanza.
    expect(search).toHaveBeenCalledTimes(2);
  });

  it('says so when the garment is not in the store any more', async () => {
    found = null;
    const element = await render();
    expect(element.textContent).toContain('ya no está en la tienda');
  });
});
