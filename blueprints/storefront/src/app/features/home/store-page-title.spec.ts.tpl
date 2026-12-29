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

  it('nombra la página de inicio en español, no por su ruta', () => {
    expect(resolve('home')).toBe('Inicio');
  });

  it('usa el nombre de cada página publicada', () => {
    expect(resolve('store')).toBe('Tienda');
    expect(resolve('new-arrivals')).toBe('Novedades');
    expect(resolve('about')).toBe('Nosotros');
  });

  it('sigue el nombre que el administrador le da a una página', () => {
    expect(resolve('store', [{ id: 'store', name: 'Catálogo', slug: 'store' }])).toBe('Catálogo');
  });

  it('trata un parámetro de página ausente como la página de inicio', () => {
    expect(resolve(null)).toBe('Inicio');
  });

  it('lo dice cuando la página no existe', () => {
    expect(resolve('nope')).toBe('Página no encontrada');
  });
});
