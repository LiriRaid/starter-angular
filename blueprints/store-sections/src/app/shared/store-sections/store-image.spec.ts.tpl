import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { createSection, type StoreSection } from '@shared/store-design/store-design';
import { STORE_IMAGE, cloudflareImages } from './store-image';
import { StoreCarouselSection } from './store-carousel-section';
import { StoreGallerySection } from './store-gallery-section';
import { StoreTwoImagesSection } from './store-two-images-section';
import { StoreImageBannerSection } from './store-image-banner-section';
import { StoreProductCard } from './store-product-card';
import { StoreSections } from './store-sections';

const PHOTO = 'https://cdn.ejemplo.com/public/product-images/tazas/1.webp';
const OPTIONS = { storeHost: 'tienda.ejemplo.com', stored: /^https:\/\/cdn\.ejemplo\.com\/public\// };

describe('fotos al tamaño al que se muestran', () => {
  it('las pide a Cloudflare solo en la tienda del dominio, y solo las fotos guardadas', () => {
    const sized = cloudflareImages('tienda.ejemplo.com', OPTIONS);
    expect(sized(PHOTO, 480)).toBe(`/cdn-cgi/image/width=480,quality=80,format=auto,fit=scale-down/${PHOTO}`);
    expect(sized('/assets/logo.svg', 480)).toBe('/assets/logo.svg');
    expect(sized('data:image/png;base64,x', 480)).toBe('data:image/png;base64,x');
    expect(sized('https://cdn.ejemplo.com/private/receipts/x.png', 480)).toContain('/private/');
    for (const host of ['localhost', 'admin.tienda.ejemplo.com']) expect(cloudflareImages(host, OPTIONS)(PHOTO, 480)).toBe(PHOTO);
  });

  const render = async <T>(component: new () => T, inputs: Record<string, unknown>): Promise<HTMLElement> => {
    TestBed.configureTestingModule({ providers: [provideRouter([]), { provide: STORE_IMAGE, useValue: (url: string, width: number) => `${width}:${url}` }] });
    const fixture = TestBed.createComponent(component);
    for (const [name, value] of Object.entries(inputs)) fixture.componentRef.setInput(name, value);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  };
  const source = (element: HTMLElement, selector: string) => element.querySelector(selector)?.getAttribute('src');
  const with_ = (type: 'carousel' | 'image-banner', settings: Record<string, unknown>): StoreSection => {
    const section = createSection(type, type);
    return { ...section, settings: { ...section.settings, ...settings } as StoreSection['settings'] };
  };

  it('una tarjeta pide su foto al tamaño de tarjeta', async () => {
    const product = { id: 'a', name: 'Falda', description: '', price: 1, brand: null, category: null, type: null, images: [PHOTO], featured: false, likes: 0, createdAt: '', sizes: [] };
    const element = await render(StoreProductCard, { product });
    expect(source(element, 'img')).toBe(`480:${PHOTO}`);
  });

  it('un banner pide la foto ancha en ancho y la del teléfono más pequeña', async () => {
    const element = await render(StoreImageBannerSection, { section: with_('image-banner', { imageUrl: PHOTO, mobileImageUrl: PHOTO }) });
    expect(source(element, '.store-image-banner img:not(.is-narrow)')).toBe(`1920:${PHOTO}`);
    expect(source(element, 'img.is-narrow')).toBe(`828:${PHOTO}`);
  });

  it.each([
    ['gallery', StoreGallerySection],
    ['two-images', StoreTwoImagesSection],
  ] as const)('las fotos de un %s esperan hasta estar cerca', async (type, component) => {
    const element = await render(component as new () => unknown, { section: createSection(type, type) });
    const images = Array.from(element.querySelectorAll('img'));
    expect(images.length).toBeGreaterThan(0);
    expect(images.map((image) => image.getAttribute('loading'))).toEqual(images.map(() => 'lazy'));
  });

  it('pide de inmediato las fotos de la sección que abre la página, y espera las de abajo', async () => {
    const element = await render(StoreSections, { sections: [createSection('gallery', 'a'), createSection('two-images', 'b')], preview: true });
    const loading = (id: string) => Array.from(element.querySelectorAll(`[data-store-section="${id}"] img`)).map((image) => image.getAttribute('loading'));
    await vi.waitFor(() => expect(loading('b').length).toBeGreaterThan(0));
    expect(loading('a').every((value) => value === null)).toBe(true);
    expect(loading('b').every((value) => value === 'lazy')).toBe(true);
  });

  // En un teléfono esas fotos se ven a la mitad o a lo ancho de la pantalla: el navegador elige el archivo que corresponde.
  it.each([
    ['gallery', StoreGallerySection, 384, 640, '(max-width: 575px) 50vw, 640px'],
    ['two-images', StoreTwoImagesSection, 750, 1200, '(max-width: 575px) 100vw, 1200px'],
  ] as const)('deja que un teléfono elija una foto más pequeña de un %s', async (type, component, small, large, sizes) => {
    const element = await render(component as new () => unknown, { section: createSection(type, type) });
    const image = element.querySelector('img:not(.is-narrow)')!;
    const url = image.getAttribute('src')!.replace(`${large}:`, '');
    expect([image.getAttribute('srcset'), image.getAttribute('sizes')]).toEqual([`${small}:${url} ${small}w, ${large}:${url} ${large}w`, sizes]);
  });

  it('no ofrece nada que elegir donde las fotos no se reducen', async () => {
    TestBed.configureTestingModule({ imports: [StoreGallerySection] });
    const fixture = TestBed.createComponent(StoreGallerySection);
    fixture.componentRef.setInput('section', createSection('gallery', 'gallery'));
    await fixture.whenStable();
    const image = (fixture.nativeElement as HTMLElement).querySelector('img')!;
    expect([image.getAttribute('srcset'), image.getAttribute('sizes')]).toEqual([null, null]);
  });

  it('el carrusel descarga una foto por diapositiva, la primera primero', async () => {
    const slides = [{ imageUrl: PHOTO, mobileImageUrl: PHOTO }, { imageUrl: PHOTO, mobileImageUrl: '' }];
    const element = await render(StoreCarouselSection, { section: with_('carousel', { slides }) });
    const images = Array.from(element.querySelectorAll<HTMLImageElement>('.carousel-slide img'));
    expect(images.map((image) => [image.getAttribute('src'), image.getAttribute('loading'), image.getAttribute('fetchpriority')])).toEqual([
      [`1920:${PHOTO}`, 'eager', 'high'],
      [`1920:${PHOTO}`, 'lazy', 'low'],
    ]);
    const phone = element.querySelector('.carousel-slide picture source')!;
    expect([phone.getAttribute('media'), phone.getAttribute('srcset')]).toEqual(['(max-width: 575px)', `828:${PHOTO}`]);
  });
});
