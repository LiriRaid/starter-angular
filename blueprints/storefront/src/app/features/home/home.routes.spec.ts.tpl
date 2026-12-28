import { TestBed } from '@angular/core/testing';
import { provideRouter, Router } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { routes } from '../../app.routes';
import { StoreDocumentSource } from '@shared/storefront/store-document';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { createSection } from '@shared/store-design/store-design';
import { provideSampleData } from '../../data.providers';

describe('rutas dinámicas de la tienda', () => {
  const setup = async () => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter(routes),
        provideSampleData(),
        {
          provide: StoreDocumentSource,
          useValue: {
            load: async () => ({
              storeDesign: {
                pages: [{ id: 'catalog', name: 'Catálogo', slug: 'catalog' }],
                sections: [createSection('header', 'header'), createSection('text', 'intro'), { ...createSection('catalog', 'products'), pageId: 'catalog' }],
              },
            }),
          },
        },
      ],
    });
    await TestBed.inject(StorefrontService).load();
    return RouterTestingHarness.create();
  };
  it('lleva la dirección del carrito al pedido, conservando lo que traía', async () => {
    const harness = await setup();
    await harness.navigateByUrl('/shopping-cart?from=mail');
    expect(TestBed.inject(Router).url).toBe('/shopping-cart/checkout?from=mail');
  }, 15000);

  it('redirige / a /home y navega a bloques de página independientes', async () => {
    const harness = await setup();
    await harness.navigateByUrl('/#home');
    expect(TestBed.inject(Router).url).toBe('/home');
    expect(harness.routeNativeElement?.querySelector('[data-store-section="intro"]')).not.toBeNull();
    await harness.navigateByUrl('/catalog');
    expect(TestBed.inject(Router).url).toBe('/catalog');
    expect(harness.routeNativeElement?.querySelector('[data-store-section="products"]')).not.toBeNull();
    expect(harness.routeNativeElement?.querySelector('[data-store-section="intro"]')).toBeNull();
    expect(harness.routeNativeElement?.querySelector('[data-store-section="header"]')).not.toBeNull();
    await harness.navigateByUrl('/home');
    expect(harness.routeNativeElement?.querySelector('[data-store-section="intro"]')).not.toBeNull();
  }, 15000);
  it('abre directamente una página publicada y muestra que no existe con direcciones desconocidas', async () => {
    const harness = await setup();
    await harness.navigateByUrl('/catalog');
    expect(harness.routeNativeElement?.querySelector('[data-store-section="products"]')).not.toBeNull();
    await harness.navigateByUrl('/missing');
    expect(harness.routeNativeElement?.querySelector('[data-store-not-found]')).not.toBeNull();
  }, 15000);
});
