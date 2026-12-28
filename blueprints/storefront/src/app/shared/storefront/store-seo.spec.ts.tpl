import { DOCUMENT } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Meta, Title } from '@angular/platform-browser';

import { CURRENCY_CODE } from '@shared/utils/format-price';
import { DEFAULT_DESCRIPTION, StoreSeo } from './store-seo';
import { SITE_LOCALE, SITE_NAME, SITE_ORIGIN } from './store-site';

describe('StoreSeo', () => {
  let seo: StoreSeo;
  let meta: Meta;
  let document: Document;
  const content = (selector: string): string | null | undefined =>
    meta.getTag(selector)?.getAttribute('content');

  beforeEach(() => {
    TestBed.configureTestingModule({});
    seo = TestBed.inject(StoreSeo);
    meta = TestBed.inject(Meta);
    document = TestBed.inject(DOCUMENT);
    TestBed.inject(Title).setTitle(`Tienda | ${SITE_NAME}`);
  });

  afterEach(() => {
    document.head.querySelectorAll('meta[name], meta[property], link[rel="canonical"]').forEach((tag) => {
      if (!tag.matches('meta[name="viewport"], meta[charset]')) tag.remove();
    });
  });

  it('uses the description of the page, with its canonical address and Open Graph', () => {
    seo.apply({ id: 'store', name: 'Tienda', slug: 'store', description: 'Todo lo que vendemos' });
    expect(content('name="description"')).toBe('Todo lo que vendemos');
    expect(document.head.querySelector('link[rel="canonical"]')?.getAttribute('href')).toBe(`${SITE_ORIGIN}/store`);
    expect(content('property="og:title"')).toBe(`Tienda | ${SITE_NAME}`);
    expect(content('property="og:description"')).toBe('Todo lo que vendemos');
    expect(content('property="og:url"')).toBe(`${SITE_ORIGIN}/store`);
    expect(content('property="og:locale"')).toBe(SITE_LOCALE);
    expect(content('name="twitter:card"')).toBe('summary_large_image');
    // La captura de la portada: lo que se ve en WhatsApp al mandar el enlace.
    expect(content('property="og:image"')).toBe(`${SITE_ORIGIN}/assets/share.png`);
    expect([content('property="og:image:width"'), content('property="og:image:height"')]).toEqual(['1200', '630']);
  });

  it('names the home page after the store, for Google and for whoever gets the link', () => {
    seo.apply({ id: 'home', name: 'Inicio', slug: 'home' });
    expect(TestBed.inject(Title).getTitle()).toBe(SITE_NAME);
    expect(content('property="og:title"')).toBe(SITE_NAME);
  });

  it('tells Google the price of a garment and whether it is in stock, and takes it away on other pages', () => {
    const photo = 'https://abc.supabase.co/storage/v1/object/public/media/top.png';
    const garment = { name: 'Top </script>', description: 'Rayas', brand: 'Lovito', price: 250, images: [photo], sizes: [{ stock: 0 }, { stock: 1 }] };
    const data = () => document.head.querySelector('script#store-product');
    seo.apply({ id: 'p1', name: 'Top', slug: 'product/top' }, photo, garment);
    // Un nombre no puede cerrar el bloque donde viaja.
    expect(data()!.textContent).not.toContain('<');
    expect(JSON.parse(data()!.textContent!)).toMatchObject({
      '@type': 'Product',
      name: 'Top </script>',
      brand: { '@type': 'Brand', name: 'Lovito' },
      offers: { '@type': 'Offer', price: 250, priceCurrency: CURRENCY_CODE, availability: 'https://schema.org/InStock', url: `${SITE_ORIGIN}/product/top` },
    });
    seo.apply({ id: 'p1', name: 'Top', slug: 'product/top' }, photo, { ...garment, sizes: [{ stock: 0 }] });
    expect(JSON.parse(data()!.textContent!).offers.availability).toBe('https://schema.org/OutOfStock');
    expect(document.head.querySelectorAll('script#store-product')).toHaveLength(1);
    seo.apply({ id: 'about', name: 'Nosotros', slug: 'about' });
    expect(data()).toBeNull();
  });

  it('falls back to the description of the store when the page has none', () => {
    seo.apply({ id: 'about', name: 'Nosotros', slug: 'about' });
    expect(content('name="description"')).toBe(DEFAULT_DESCRIPTION);
    expect(DEFAULT_DESCRIPTION.length).toBeLessThanOrEqual(160);
  });

  it('shares the photo of a product, without the size of the home capture', () => {
    const photo = 'https://cdn.ejemplo.com/taza.png';
    seo.apply({ id: 'p1', name: 'Taza', slug: 'product/taza' }, photo);
    expect(content('property="og:image"')).toBe(photo);
    expect(meta.getTag('property="og:image:width"')).toBeNull();
    expect(content('name="twitter:image"')).toBe(content('property="og:image"'));
  });

  it('keeps one canonical link when the page changes', () => {
    seo.apply({ id: 'home', name: 'Inicio', slug: 'home' });
    seo.apply({ id: 'store', name: 'Tienda', slug: 'store' });
    expect(document.head.querySelectorAll('link[rel="canonical"]')).toHaveLength(1);
    expect(document.head.querySelector('link[rel="canonical"]')?.getAttribute('href')).toBe(`${SITE_ORIGIN}/store`);
  });

  it('asks not to index a route that is not a page, and indexes again on a real one', () => {
    seo.apply({ id: 'home', name: 'Inicio', slug: 'home' });
    seo.apply(undefined);
    expect(content('name="robots"')).toBe('noindex');
    expect(document.head.querySelector('link[rel="canonical"]')).toBeNull();
    seo.apply({ id: 'home', name: 'Inicio', slug: 'home' });
    expect(meta.getTag('name="robots"')).toBeNull();
  });
});
