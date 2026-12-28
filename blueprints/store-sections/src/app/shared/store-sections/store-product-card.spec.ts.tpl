import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { signal } from '@angular/core';
import { StoreProductCard } from './store-product-card';
import { STORE_LIKES } from './store-products';

describe('StoreProductCard', () => {
  const product = { id: 'p1', name: 'Blusa', description: '', price: 250, brand: null, category: null, type: null, images: [], featured: false, likes: 0, createdAt: '2026-12-24T00:00:00Z', sizes: [{ size: 'M', stock: 0 }] };

  it('muestra la foto de la talla elegida: la primera foto va con la primera talla', async () => {
    TestBed.configureTestingModule({ imports: [StoreProductCard], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductCard);
    fixture.componentRef.setInput('product', { ...product, images: ['https://cdn.test/s.webp', 'https://cdn.test/m.webp'], sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: 1 }] });
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const photo = () => element.querySelector('.store-card-photo img')!.getAttribute('src');
    expect(photo()).toContain('s.webp');
    Array.from(element.querySelectorAll<HTMLButtonElement>('.store-card-sizes button')).find((entry) => entry.textContent?.trim() === 'M')!.click();
    await fixture.whenStable();
    expect(photo()).toContain('m.webp');
  });

  // Las primeras de la rejilla son lo que se ve al abrir: su foto no espera a que se calcule la página.
  it('pide la foto de inmediato cuando está entre las primeras', async () => {
    TestBed.configureTestingModule({ imports: [StoreProductCard], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductCard);
    fixture.componentRef.setInput('product', { ...product, images: ['https://cdn.test/s.webp'] });
    await fixture.whenStable();
    const photo = () => (fixture.nativeElement as HTMLElement).querySelector('.store-card-photo img')!;
    expect([photo().getAttribute('loading'), photo().getAttribute('fetchpriority')]).toEqual(['lazy', null]);
    fixture.componentRef.setInput('priority', true);
    await fixture.whenStable();
    expect([photo().getAttribute('loading'), photo().getAttribute('fetchpriority')]).toEqual(['eager', 'high']);
  });

  it('mantiene a la vista una prenda agotada, marcada y sin forma de añadirla', async () => {
    TestBed.configureTestingModule({ imports: [StoreProductCard], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductCard);
    fixture.componentRef.setInput('product', product);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    expect(element.querySelector('.store-card-stock.is-out')!.textContent).toContain('Agotado');
    // La foto se atenúa.
    expect(element.querySelector('.store-card-photo')!.hasAttribute('data-sold-out')).toBe(true);
    const add = element.querySelector<HTMLButtonElement>('button.store-card-add')!;
    expect(add.textContent).toContain('No disponible');
    expect(add.disabled).toBe(true);
    // Solo aquí la cantidad se estrecha, para que «No disponible» quepa entero a su lado.
    expect(element.querySelector('.store-card-buy')!.hasAttribute('data-sold-out')).toBe(true);
  });

  it('dice junto al corazón a cuántos les gusta, con el propio del visitante al momento, y nada cuando a nadie', async () => {
    const liked = signal<ReadonlySet<string>>(new Set());
    const shift = signal<Readonly<Record<string, number>>>({});
    const toggle = (id: string) => {
      liked.set(new Set([id]));
      shift.set({ [id]: 1 });
    };
    TestBed.configureTestingModule({ imports: [StoreProductCard], providers: [provideRouter([]), { provide: STORE_LIKES, useValue: { liked, toggle, shift } }] });
    const fixture = TestBed.createComponent(StoreProductCard);
    fixture.componentRef.setInput('product', product);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const heart = element.querySelector<HTMLButtonElement>('.store-card-like')!;
    expect(heart.querySelector('.store-like-count')).toBeNull();
    fixture.componentRef.setInput('product', { ...product, likes: 12 });
    await fixture.whenStable();
    expect(heart.querySelector('.store-like-count')!.textContent!.trim()).toBe('12');
    expect(heart.getAttribute('aria-label')).toContain('12');
    heart.click();
    await fixture.whenStable();
    expect(heart.querySelector('.store-like-count')!.textContent!.trim()).toBe('13');
  });
});
