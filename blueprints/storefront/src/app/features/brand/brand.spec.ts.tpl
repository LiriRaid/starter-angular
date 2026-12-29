import { Component, input } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';

import { routes } from '../../app.routes';
import { StoreSeo } from '@shared/storefront/store-seo';
import { SITE_NAME } from '@shared/storefront/store-site';
import { STORE_PRODUCT_SEARCH } from '@shared/store-sections/store-products';
import { Brand } from './brand';
import { StoreShell } from '@shared/store-shell/store-shell';

/** La cabecera y el pie publicados no son de esta prueba. */
@Component({ selector: '__PREFIX__-store-shell', template: '<ng-content />' })
class Shell {
  readonly wide = input(false);
}

describe('Brand', () => {
  const apply = vi.fn();
  const empty = { items: [], total: 0, options: { category: [], type: [], brand: [], size: [] } };
  const fetch = vi.fn(async () => empty);

  beforeEach(() => {
    vi.clearAllMocks();
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        { provide: StoreSeo, useValue: { apply } },
        { provide: STORE_PRODUCT_SEARCH, useValue: { cached: () => undefined, fetch } },
      ],
    });
    TestBed.overrideComponent(Brand, { remove: { imports: [StoreShell] }, add: { imports: [Shell] } });
  });

  it('tiene su propia dirección en la tienda', () => {
    expect(routes.some((route) => route.path === 'brand/:brand')).toBe(true);
  });

  it('pide las prendas de la marca de la dirección, nombra la página por ella y lleva a la tienda', async () => {
    const fixture = TestBed.createComponent(Brand);
    fixture.componentRef.setInput('brand', 'Panda');
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element.textContent).toContain('Todavía no hay productos de Panda');
    });
    expect(fetch).toHaveBeenCalledWith(expect.objectContaining({ brand: 'Panda' }));
    expect(document.title).toBe(`Panda | ${SITE_NAME}`);
    // Sin productos a la venta no se indexa.
    expect(apply.mock.calls.at(-1)).toEqual([undefined]);
    const go = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    element.querySelector<HTMLAnchorElement>('.brand-empty a')!.click();
    expect(go).toHaveBeenCalledWith('/store');
  });

  it('se indexa con su propia dirección cuando la marca tiene algo que vender', async () => {
    fetch.mockResolvedValueOnce({ ...empty, total: 1 });
    const fixture = TestBed.createComponent(Brand);
    fixture.componentRef.setInput('brand', 'Panda');
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(apply).toHaveBeenCalledWith(expect.objectContaining({ name: 'Panda', slug: 'brand/Panda' }));
    });
    expect(apply).not.toHaveBeenCalledWith(undefined);
  });
});
