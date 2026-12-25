import { TestBed } from '@angular/core/testing';
import { convertToParamMap, type ActivatedRouteSnapshot, type RouterStateSnapshot } from '@angular/router';

import { DEFAULT_PAGES } from '@shared/store-design/store-pages';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { storePageTitle } from './store-page-title';

describe('storePageTitle', () => {
  const resolve = (page: string | null, pages: readonly { id: string; name: string; slug: string }[] = DEFAULT_PAGES): unknown => {
    TestBed.resetTestingModule();
    TestBed.configureTestingModule({ providers: [{ provide: StorefrontService, useValue: { design: () => ({ pages }) } }] });
    const route = { paramMap: convertToParamMap(page === null ? {} : { page }) } as ActivatedRouteSnapshot;
    return TestBed.runInInjectionContext(() => storePageTitle(route, {} as RouterStateSnapshot));
  };

  it('names the home page in Spanish, not by its route', () => {
    expect(resolve('home')).toBe('Inicio');
  });

  it('uses the name of each published page', () => {
    expect(resolve('store')).toBe('Tienda');
    expect(resolve('new-arrivals')).toBe('Novedades');
    expect(resolve('about')).toBe('Nosotros');
  });

  it('follows the name the administrator gives a page', () => {
    expect(resolve('store', [{ id: 'store', name: 'Catálogo', slug: 'store' }])).toBe('Catálogo');
  });

  it('treats a missing page parameter as the home page', () => {
    expect(resolve(null)).toBe('Inicio');
  });

  it('says so when the page does not exist', () => {
    expect(resolve('nope')).toBe('Página no encontrada');
  });
});
