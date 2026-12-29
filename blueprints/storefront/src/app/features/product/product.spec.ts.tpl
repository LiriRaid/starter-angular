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

  it('muestra la prenda con su precio, la primera talla con existencias y otras para llevar', async () => {
    const element = await render();
    expect(element.querySelector('h1')?.textContent).toContain('Blusa café a rayas');
    expect(element.textContent).toContain('$ 350.00');
    expect(element.textContent).toContain('Variante M');
    expect(element.textContent).toContain('1 en stock');
    await vi.waitFor(() => expect(element.querySelector('.product-related')?.textContent).toContain('Blusa azul'));
    expect(element.querySelector('.product-related')?.textContent).not.toContain('Blusa café a rayas');
  });

  it('da a Google el precio y las existencias de la prenda', async () => {
    await render();
    const data = JSON.parse(document.head.querySelector('script#store-product')!.textContent!);
    expect([data.name, data.offers.price, data.offers.availability]).toEqual(['Blusa café a rayas', 350, 'https://schema.org/InStock']);
  });

  it('quita los datos de la prenda al salir de su página', async () => {
    await render();
    expect(document.head.querySelector('script#store-product')).not.toBeNull();
    // Al salir se destruye la ficha, vaya a donde vaya después.
    TestBed.resetTestingModule();
    expect(document.head.querySelector('script#store-product')).toBeNull();
  });

  it('une cada foto a su talla: elegir una muestra su foto, y pulsar una foto marca su talla', async () => {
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

  it('añade al carrito la variante elegida, y «Comprar ahora» además va al pedido', async () => {
    const element = await render();
    const go = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    button(element, 'Agregar al carrito').click();
    expect(add).toHaveBeenCalledWith('a:M', 1);
    button(element, 'Comprar ahora').click();
    expect(add).toHaveBeenCalledTimes(2);
    expect(go).toHaveBeenCalledWith('/shopping-cart/checkout');
  });

  it('abre con un enlace antiguo con el id, y deja la dirección formada con el nombre', async () => {
    const replace = vi.spyOn(TestBed.inject(Location), 'replaceState');
    await render();
    expect(replace).toHaveBeenCalledWith('/product/blusa-cafe-a-rayas');
  });

  it('conserva por el id el carrito y los me gusta cuando se abre por su nombre', async () => {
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
  it('conserva la página que envió el servidor mientras el navegador la vuelve a leer', () => {
    sent = item();
    slow = true;
    const fixture = TestBed.createComponent(Product);
    fixture.componentRef.setInput('id', 'blusa-cafe-a-rayas');
    fixture.detectChanges();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('h1')?.textContent).toContain('Blusa café a rayas');
    expect(element.querySelector('.sa-skr-loading .product')).toBeNull();
  });

  it('dibuja la forma de la página, con el marcador de carga, mientras aún no hay nada', () => {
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

  it('no busca sugerencias otra vez cuando se vuelve a leer del servidor la misma prenda', async () => {
    sent = item();
    await render();
    await new Promise((resolve) => setTimeout(resolve));
    // Una vez las de su tipo y otra las últimas, porque con las suyas no alcanza.
    expect(search).toHaveBeenCalledTimes(2);
  });

  it('lo dice cuando la prenda ya no está en la tienda', async () => {
    found = null;
    const element = await render();
    expect(element.textContent).toContain('ya no está en la tienda');
  });
});
