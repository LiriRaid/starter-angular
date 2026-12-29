import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { StoreProductView } from './store-product-view';

describe('StoreProductView', () => {
  const garment = (stockOfM: number) => ({
    id: 'p1', name: 'Blusa', description: '', price: 250, brand: null, category: null, type: null, featured: false, likes: 0, createdAt: '2026-12-24T00:00:00Z',
    images: ['https://cdn.test/s.webp', 'https://cdn.test/m.webp'],
    sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: stockOfM }],
  });

  it('cambia también la foto cuando la talla elegida se agota mientras se vuelve a leer la misma prenda', async () => {
    TestBed.configureTestingModule({ imports: [StoreProductView], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(StoreProductView);
    fixture.componentRef.setInput('product', garment(1));
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const photo = () => element.querySelector('.product-photo')!.getAttribute('src');
    Array.from(element.querySelectorAll<HTMLButtonElement>('.product-sizes button')).find((entry) => entry.textContent?.trim() === 'M')!.click();
    await fixture.whenStable();
    expect(photo()).toContain('m.webp');
    fixture.componentRef.setInput('product', garment(0));
    await fixture.whenStable();
    expect(element.querySelector('.product-sizes .is-selected')!.textContent!.trim()).toBe('S');
    expect(photo()).toContain('s.webp');
  });
});
