import { signal } from '@angular/core';
import { DeferBlockState, TestBed, type ComponentFixture } from '@angular/core/testing';
import { STORE_PRODUCTS } from './store-products';
import { Router } from '@angular/router';

import { createSection, type StoreSection } from '@shared/store-design/store-design';
import { StoreSections } from './store-sections';

describe('StoreSections', () => {
  let fixture: ComponentFixture<StoreSections>;

  const render = async (
    sections: readonly StoreSection[],
    preview = false,
  ): Promise<HTMLElement> => {
    fixture = TestBed.createComponent(StoreSections);
    fixture.componentRef.setInput('sections', sections);
    fixture.componentRef.setInput('preview', preview);
    await fixture.whenStable();
    // Fuera de la vista previa cada sección espera a que el navegador quede libre: aquí se dibuja ya.
    for (const block of await fixture.getDeferBlocks())
      await block.render(DeferBlockState.Complete);
    return fixture.nativeElement as HTMLElement;
  };

  it('says so in a section whose code could not be loaded, so it is not left empty', async () => {
    fixture = TestBed.createComponent(StoreSections);
    fixture.componentRef.setInput('sections', [createSection('text', 't'), createSection('footer', 'f')]);
    await fixture.whenStable();
    for (const block of await fixture.getDeferBlocks()) await block.render(DeferBlockState.Error);
    const sections = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('[data-store-section]'));
    expect(sections.map((section) => section.querySelector('.store-section-failed') !== null)).toEqual([true, true]);
  });

  const drawn = (element: HTMLElement): (string | undefined)[] =>
    Array.from(element.querySelectorAll<HTMLElement>('[data-store-section]')).map(
      (node) => node.dataset['storeSection'],
    );

  it('leaves unpainted only what starts further down the published page, never the header or the footer', async () => {
    const sections = (['header', 'announcement', 'carousel', 'catalog', 'benefits', 'footer'] as const).map((type) => createSection(type, type));
    const skipped = (element: HTMLElement) => Array.from(element.querySelectorAll<HTMLElement>('.store-section.is-below-fold')).map((node) => node.dataset['storeSection']);
    expect(skipped(await render(sections))).toEqual(['catalog', 'benefits']);
    expect(skipped(await render(sections, true))).toEqual([]);
  });

  it('emits independent framing keys for two appearances of the same gallery image', async () => {
    const section = createSection('gallery', 'gallery');
    const original = section.settings['images'] as readonly Record<string, string>[];
    const images: readonly Record<string, string>[] = original
      .slice(0, 2)
      .map((item) => ({ ...item, imageUrl: '/same.jpg' }));
    const element = await render([{ ...section, settings: { ...section.settings, images } }], true);
    const photos = element.querySelectorAll<HTMLElement>('[data-store-section="gallery"] img');
    const emit = vi.spyOn(fixture.componentInstance.imageFramingChange, 'emit');
    photos[0]?.dispatchEvent(
      new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true }),
    );
    photos[1]?.dispatchEvent(
      new KeyboardEvent('keydown', { key: 'ArrowLeft', bubbles: true, cancelable: true }),
    );
    expect(emit).toHaveBeenNthCalledWith(
      1,
      expect.objectContaining({ image: `item:images:${images[0]?.['__frameId']}:imageUrl` }),
    );
    expect(emit).toHaveBeenNthCalledWith(
      2,
      expect.objectContaining({ image: `item:images:${images[1]?.['__frameId']}:imageUrl` }),
    );
  });

  it.each(['catalog', 'product-carousel'] as const)(
    'frames a product image in %s',
    async (type) => {
      const section = createSection(type, type);
      const settings = {
        ...section.settings,
        products: [{ imageUrl: '/product.jpg', name: 'A', price: '1' }],
      };
      const element = await render([{ ...section, settings }], true);
      const image = element.querySelector<HTMLElement>(
        `[data-store-section="${type}"] .store-product img`,
      );
      const emit = vi.spyOn(fixture.componentInstance.imageFramingChange, 'emit');
      image?.dispatchEvent(
        new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true }),
      );
      expect(emit).toHaveBeenCalledWith(
        expect.objectContaining({ sectionId: type, image: 'product:0', focus: { x: 51, y: 50 } }),
      );
    },
  );

  it('frames timeline images without changing the timeline content', async () => {
    const section = createSection('timeline', 'timeline');
    const original = section.settings['items'] as readonly Record<string, string>[];
    const items: readonly Record<string, string>[] = original.map((item) => ({
      ...item,
      imageUrl: '/timeline.jpg',
    }));
    const element = await render([{ ...section, settings: { ...section.settings, items } }], true);
    const image = element.querySelector<HTMLElement>(
      '[data-store-section="timeline"] .sa-timeline-image',
    );
    const emit = vi.spyOn(fixture.componentInstance.imageFramingChange, 'emit');
    image?.dispatchEvent(
      new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true }),
    );
    expect(emit).toHaveBeenCalledWith(
      expect.objectContaining({
        image: `item:items:${items[0]?.['__frameId']}:imageUrl`,
        focus: { x: 51, y: 50 },
      }),
    );
  });

  it('draws the visible sections in their order, each one with its own piece', async () => {
    const hidden = { ...createSection('gallery', 'g'), visible: false };
    const element = await render([
      createSection('header', 'h'),
      createSection('text', 't'),
      hidden,
      createSection('footer', 'n'),
    ]);
    expect(drawn(element)).toEqual(['h', 't', 'n']);
    expect(element.querySelector('[data-store-section="t"] .store-heading')?.textContent).toBe(
      'Hecho para durar',
    );
    expect(element.querySelector('[data-store-section="n"] .store-newsletter')).not.toBeNull();
  });

  it('emits keyboard and pointer framing changes for the image banner in preview only', async () => {
    const element = await render([createSection('image-banner', 'banner')], true);
    const banner = element.querySelector<HTMLElement>('.store-image-banner');
    if (!banner) throw new Error('The image banner was not rendered.');
    const emit = vi.spyOn(fixture.componentInstance.imageFramingChange, 'emit');
    banner.dispatchEvent(
      new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true, cancelable: true }),
    );
    expect(emit).toHaveBeenCalledWith(
      expect.objectContaining({ sectionId: 'banner', device: 'desktop', focus: { x: 50, y: 51 } }),
    );
    Object.defineProperty(banner, 'setPointerCapture', { value: vi.fn() });
    vi.spyOn(banner, 'getBoundingClientRect').mockReturnValue({
      width: 200,
      height: 100,
    } as DOMRect);
    const image = banner.querySelector('img');
    if (!image) throw new Error('The banner image was not rendered.');
    Object.defineProperty(image, 'naturalWidth', { value: 400 });
    Object.defineProperty(image, 'naturalHeight', { value: 400 });
    const pointer = (name: string, x: number, y: number): void => {
      const event = new MouseEvent(name, {
        bubbles: true,
        cancelable: true,
        clientX: x,
        clientY: y,
        button: 0,
      });
      Object.defineProperty(event, 'pointerId', { value: 1 });
      banner.dispatchEvent(event);
    };
    pointer('pointerdown', 40, 40);
    pointer('pointermove', 60, 60);
    pointer('pointerup', 60, 60);
    expect(emit).toHaveBeenCalledWith(
      expect.objectContaining({ sectionId: 'banner', device: 'desktop', focus: { x: 50, y: 30 } }),
    );
    fixture.componentRef.setInput('previewDevice', 'mobile');
    fixture.detectChanges();
    banner.dispatchEvent(
      new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true }),
    );
    expect(emit).toHaveBeenCalledWith(
      expect.objectContaining({ sectionId: 'banner', device: 'mobile', focus: { x: 51, y: 50 } }),
    );
    fixture.componentRef.setInput('preview', false);
    fixture.detectChanges();
    emit.mockClear();
    banner.dispatchEvent(
      new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true, cancelable: true }),
    );
    expect(emit).not.toHaveBeenCalled();
  });

  it('renders both persisted image focal points in the storefront', async () => {
    const section = createSection('image-banner', 'banner');
    const imageUrl = String(section.settings['imageUrl']);
    const element = await render([
      {
        ...section,
        framing: { [imageUrl]: { desktop: { x: 20, y: 80 }, mobile: { x: 75, y: 10 } } },
      },
    ]);
    const image = element.querySelector<HTMLElement>('.store-image-banner img');
    expect(image?.style.getPropertyValue('--frame-desktop')).toBe('20% 80%');
    expect(image?.style.getPropertyValue('--frame-mobile')).toBe('75% 10%');
  });

  it.each(['image-with-text', 'split-banner', 'featured-product'] as const)(
    'supports keyboard framing in %s',
    async (type) => {
      const initial = createSection(type, type);
      const section = {
        ...initial,
        settings: { ...initial.settings, imageUrl: '/test-image.jpg' },
      };
      const element = await render([section], true);
      const image = element.querySelector<HTMLElement>(`[data-store-section="${type}"] img`);
      if (!image) throw new Error('The image was not rendered.');
      const emit = vi.spyOn(fixture.componentInstance.imageFramingChange, 'emit');
      image.dispatchEvent(
        new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true, cancelable: true }),
      );
      expect(emit).toHaveBeenCalledWith(
        expect.objectContaining({ sectionId: type, device: 'desktop', focus: { x: 51, y: 50 } }),
      );
    },
  );

  it('draws one piece for every type of the contract', async () => {
    const types = [
      'header',
      'text',
      'multicolumn',
      'timeline',
      'carousel',
      'image-banner',
      'image-with-text',
      'split-banner',
      'two-images',
      'four-images',
      'gallery',
      'catalog',
      'shop',
      'product-carousel',
      'collection-list',
      'featured-product',
      'announcement',
      'benefits',
      'faq',
      'contact',
      'footer',
    ] as const;
    const element = await render(types.map((type) => createSection(type, type)));
    for (const type of types) {
      expect(
        element.querySelector(`[data-store-section="${type}"]`)?.children.length,
        type,
      ).toBeGreaterThan(0);
    }
  });

  it('draws the footer: newsletter beside the columns, then brand and social links, then the rights line', async () => {
    const footer = createSection('footer', 'f');
    const element = await render([
      {
        ...footer,
        settings: {
          ...footer.settings,
          brand: 'Mi tienda',
          showSocial: true,
          socialLinks: [{ network: 'instagram', href: 'https://instagram.com/mitienda' }],
          infoLinks: [{ label: 'Tienda', href: '/store' }, { label: 'Guía de variantes', href: '' }],
        },
      },
    ]);
    const block = element.querySelector('footer.store-footer') as HTMLElement;
    const top = block.querySelector('.store-footer-top') as HTMLElement;
    expect(top.querySelector('.store-footer-newsletter input[type="email"]')).not.toBeNull();
    expect(top.querySelector('.store-footer-newsletter h2')?.textContent?.trim()).toBe('Boletín');
    expect(Array.from(top.querySelectorAll('.store-footer-column h3'), (title) => title.textContent?.trim())).toEqual(['Información', 'Nosotros', 'Políticas']);
    const info = top.querySelector('.store-footer-column') as HTMLElement;
    expect(info.querySelector('a')?.getAttribute('href')).toBe('/store');
    expect(info.querySelectorAll('a')).toHaveLength(1);
    expect(info.textContent).toContain('Guía de variantes');
    const middle = block.querySelector('.store-footer-middle') as HTMLElement;
    expect(middle.querySelector('.store-footer-brand')?.textContent).toContain('Mi tienda');
    expect(Array.from(middle.querySelectorAll('.store-footer-social a'), (link) => link.getAttribute('aria-label'))).toEqual(['Instagram']);
    expect(block.querySelector('.store-footer-legal')?.textContent?.replace(/\s+/g, ' ').trim()).toBe(
      `© ${new Date().getFullYear()} MI TIENDA. Todos los derechos reservados.`,
    );
  });

  it('shows «Síguenos» only when it is on, with the networks that were added', async () => {
    const footer = createSection('footer', 'f');
    expect((await render([footer])).querySelector('.store-footer-follow')).toBeNull();
    const element = await render([{ ...footer, settings: { ...footer.settings, showSocial: true, socialLinks: [{ network: 'telegram', href: 'https://t.me/mitienda' }, { network: 'x', href: '' }, { network: '', href: '' }] } }]);
    const social = element.querySelector('.store-footer-social') as HTMLElement;
    expect(Array.from(social.querySelectorAll('[aria-label]'), (node) => node.getAttribute('aria-label'))).toEqual(['Telegram', 'X']);
    expect(social.querySelectorAll('li svg')).toHaveLength(2);
    expect(social.querySelectorAll('a')).toHaveLength(1);
  });

  it('glues a full width section above or below only when it was chosen to', async () => {
    const banner = createSection('image-banner', 'b');
    const full = (id: string, settings: Record<string, boolean | string>) => ({ ...banner, id, settings: { ...banner.settings, ...settings } });
    const element = await render([
      full('glued', { width: 'full', spaceTop: false, spaceBottom: false }),
      full('spaced', { width: 'full' }),
      full('contained', { spaceTop: false, spaceBottom: false }),
    ]);
    const classes = (id: string) => Array.from(element.querySelector(`[data-store-section="${id}"]`)!.classList).filter((name) => name.startsWith('is-f'));
    expect(classes('glued')).toEqual(['is-full', 'is-flush-top', 'is-flush-bottom']);
    expect(classes('spaced')).toEqual(['is-full']);
    expect(classes('contained')).toEqual([]);
  });

  it('shows the products of the catalog a page at a time', async () => {
    const catalog = createSection('catalog', 'c');
    const element = await render([{ ...catalog, settings: { ...catalog.settings, limit: 10, perPage: 4 } }]);
    const shown = (): number => element.querySelectorAll('[data-store-section="c"] .store-product').length;
    expect(shown()).toBe(4);
    const last = Array.from(element.querySelectorAll<HTMLButtonElement>('.sa-paginator button')).find((button) => button.textContent?.trim() === '3')!;
    last.click();
    fixture.detectChanges();
    expect(shown()).toBe(2);
  });

  it('has no paginator while every product fits in one page', async () => {
    const element = await render([createSection('catalog', 'c')]);
    expect(element.querySelector('.sa-paginator')).toBeNull();
  });

  it('sizes the contact title like a section title and does not link a phone with no digits', async () => {
    const contact = createSection('contact', 'c');
    const element = await render([{ ...contact, settings: { ...contact.settings, phone: 'Pronto' } }]);
    const block = element.querySelector('[data-store-section="c"]') as HTMLElement;
    expect(block.querySelector('h2')?.classList.contains('store-title')).toBe(true);
    expect(block.textContent).toContain('Pronto');
    expect(block.querySelector('a[href^="tel:"]')).toBeNull();
  });

  it('draws the published products in the catalog sections instead of the samples', async () => {
    TestBed.configureTestingModule({
      providers: [{ provide: STORE_PRODUCTS, useValue: signal([{ id: 'p', name: 'Blusa real', description: '', price: 99, brand: null, category: null, type: null, images: [], featured: true, likes: 0, createdAt: '2026-12-22', sizes: [{ size: 'M', stock: 1 }] }]) }],
    });
    const element = await render([createSection('catalog', 'c'), createSection('product-carousel', 'r'), createSection('featured-product', 'f')]);
    for (const id of ['c', 'r', 'f']) {
      const block = element.querySelector(`[data-store-section="${id}"]`) as HTMLElement;
      expect(block.textContent, id).toContain('Blusa real');
      expect(block.querySelectorAll('.store-card'), id).toHaveLength(1);
    }
    expect(element.textContent).not.toContain('Bolso de cuero');
  });

  it('spreads the collections over the width according to how many are shown', async () => {
    const list = createSection('collection-list', 'c');
    const element = await render([1, 2, 6].map((limit) => ({ ...list, id: `c${limit}`, settings: { ...list.settings, limit } })));
    const columns = (limit: number) => (element.querySelector(`[data-store-section="c${limit}"] .store-grid`) as HTMLElement).style.getPropertyValue('--columns');
    expect([columns(1), columns(2), columns(6)]).toEqual(['1', '2', '3']);
  });

  it('lays a long text out as a centered column, with its lines in capitals as subheadings', async () => {
    const text = createSection('text', 't');
    const element = await render([{ ...text, settings: { ...text.settings, alignment: 'column', body: 'Un párrafo.\nPEDIDOS Y PAGOS\nOtro párrafo.' } }]);
    const block = element.querySelector('[data-store-section="t"] .store-text') as HTMLElement;
    expect(block.classList.contains('is-column')).toBe(true);
    expect(Array.from(block.querySelectorAll('h3.store-subheading'), (node) => node.textContent?.trim())).toEqual(['PEDIDOS Y PAGOS']);
    expect(block.querySelectorAll('p.store-body')).toHaveLength(2);
  });

  it('repeats the announcement for the marquee, read only once', async () => {
    const element = await render([createSection('announcement', 'a')]);
    const items = element.querySelectorAll('.store-announcement-item');
    expect(items.length).toBeGreaterThan(1);
    expect(element.querySelectorAll('.store-announcement-item[aria-hidden="true"]')).toHaveLength(items.length - 1);
    expect(element.querySelectorAll('.store-announcement-item a:not([tabindex="-1"])')).toHaveLength(1);
  });

  it('says a product row has nothing yet instead of leaving its arrows over an empty strip', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: STORE_PRODUCTS, useValue: signal([]) }] });
    const element = await render([createSection('product-carousel', 'r')]);
    const block = element.querySelector('[data-store-section="r"]') as HTMLElement;
    expect(block.textContent).toContain('Pronto habrá productos');
    expect(block.querySelector('.store-arrow')).toBeNull();
  });

  it('uses reusable buttons for section links and product carousel controls', async () => {
    const element = await render(
      [
        createSection('text', 'text'),
        createSection('image-banner', 'banner'),
        createSection('image-with-text', 'image-text'),
        createSection('product-carousel', 'products'),
      ],
      true,
    );
    for (const id of ['text', 'banner', 'image-text']) {
      expect(
        element.querySelector(`[data-store-section="${id}"] sa-button a[href]`),
        id,
      ).not.toBeNull();
    }
    expect(
      element.querySelectorAll('[data-store-section="products"] sa-button.store-arrow button')
        .length,
    ).toBe(2);
  });

  it('forwards newsletter addresses for the host application to subscribe', async () => {
    const element = await render([createSection('footer', 'newsletter')], true);
    const input = element.querySelector<HTMLInputElement>('sa-input input');
    const button = element.querySelector<HTMLButtonElement>('sa-button button');
    const subscribe = vi.spyOn(fixture.componentInstance.newsletterSubscribe, 'emit');
    if (!input || !button) throw new Error('The newsletter controls were not rendered.');

    input.value = 'reader@example.com';
    input.dispatchEvent(new Event('input', { bubbles: true }));
    fixture.detectChanges();
    button.click();

    expect(subscribe).toHaveBeenCalledWith('reader@example.com');
  });

  it('emits the featured section when the reusable add-to-cart button is pressed', async () => {
    const section = createSection('featured-product', 'featured');
    const element = await render([section], true);
    const add = vi.spyOn(fixture.componentInstance.addToCart, 'emit');
    const button = element.querySelector<HTMLButtonElement>(
      '[data-store-section="featured"] sa-button button',
    );
    expect(button?.disabled).toBe(false);
    button?.click();
    expect(add).toHaveBeenCalledWith(section);
  });

  it('paints the page with the colours of the store, and a section whose colour left the palette like the page', async () => {
    const element = await render([
      { ...createSection('text', 't'), colors: { background: 'surface:slate' } },
    ]);
    const section = element.querySelector('[data-store-section="t"]') as HTMLElement;
    expect(
      (element.querySelector('.store-page') as HTMLElement).style.getPropertyValue('--light-store-bg'),
    ).toBe('#fbfaf8');
    expect(section.classList).not.toContain('is-filled');
  });

  it('sends both modes to the store, so the server page is right before the app loads, and only the shown one to the preview', async () => {
    const section = createSection('text', 't');
    const live = await render([section]);
    const page = live.querySelector('.store-page') as HTMLElement;
    const painted = live.querySelector('[data-store-section="t"]') as HTMLElement;
    for (const element of [page, painted]) {
      expect(element.style.getPropertyValue('--light-store-bg')).toBe('#fbfaf8');
      expect(element.style.getPropertyValue('--dark-store-bg')).toBe('#161412');
      expect(element.style.getPropertyValue('--store-bg')).toBe('');
    }
    const preview = await render([section], true);
    const shown = preview.querySelector('.store-page') as HTMLElement;
    expect(shown.style.getPropertyValue('--store-bg')).toBe('#fbfaf8');
    expect(shown.style.getPropertyValue('--dark-store-bg')).toBe('');
  });

  it('takes in the published store the chosen text and the button text of the mode, as the preview does', async () => {
    await render([createSection('header', 'header')], false);
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent ?? '').join('\n');
    for (const name of ['chosen-text', 'on-accent-text']) {
      expect(styles).toContain(`--store-${name}: var(--light-store-${name})`);
    // Lo que el visitante ve en claro u oscuro sale de este mapa: sin él solo cambiaría la vista previa.
    for (const mode of ['light', 'dark']) expect(styles).toContain(`--store-chosen-primary: var(--${mode}-store-chosen-primary)`);
      expect(styles).toContain(`--store-${name}: var(--dark-store-${name})`);
    }
  });

  it('scopes SA component accents, button foregrounds and carets to the ecommerce section palette', async () => {
    await render([createSection('header', 'header')], true);
    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toContain('--sa-primary-color: var(--store-control-accent)');
    expect(styles).toContain('--app-primary-button-bg: var(--store-control-accent)');
    // El texto se calcula del color que el botón pinta de verdad.
    expect(styles).toContain('--sa-primary-contrast-color: var(--store-on-accent-text, #fff)');
    expect(styles).toContain('--app-primary-button-disabled-text: var(--store-on-accent-text, #fff)');
    expect(styles).toContain('--app-caret-color: var(--store-control-accent)');
    expect(styles).toContain('--app-text-primary: var(--store-primary)');
    // Los tonos de hover, presionado y los claros también son de la tienda, y alcanzan a lo que no es una sección.
    expect(styles).toContain('--sa-primary-hover-color: color-mix(in srgb, var(--store-control-accent) 88%, black)');
    expect(styles).toContain('--sa-primary-200: color-mix(in srgb, var(--store-control-accent) 40%, transparent)');
    expect(styles).toMatch(/\.store-section,\s*__PREFIX__-store-page-frame,\s*__PREFIX__-store-chat > \.chat,\s*\.store-cart-drawer-content/);
  });

  it('keeps the footer out of sight while a section is still on its way, and moves the content as it arrives', async () => {
    await render([createSection('text', 't'), createSection('footer', 'f')]);
    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toMatch(/:has\(> \.store-section:not\(\.is-header\):not\(\.is-footer\):empty\) > \.store-section\.is-footer\s*\{\s*visibility: hidden/);
    // La entrada es del contenido: la caja llega vacía y animarla a ella lo hacía aparecer de golpe.
    expect(styles).toMatch(/\.store-section\.store-enter > \*\s*\{\s*animation: store-enter/);
  });

  it('brings in what is already on screen the way the panel chose, not always rising', async () => {
    const section = (id: string, animation: string) => {
      const made = createSection('text', id);
      return { ...made, settings: { ...made.settings, animation } };
    };
    const element = await render([section('a', 'fade'), section('b', 'zoom'), section('c', 'up')]);
    expect(Array.from(element.querySelectorAll('[data-store-section]'), (node) => node.getAttribute('data-enter'))).toEqual(['fade', 'zoom', 'up']);
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    for (const name of ['fade', 'zoom']) expect(styles).toMatch(new RegExp(`\\.store-section\\.store-enter\\[data-enter=['"]?${name}['"]?\\] > \\*\\s*\\{\\s*animation-name: store-enter-${name}`));
  });

  it('keeps the links still in a preview, and in the store opens its own pages without reloading', async () => {
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    const click = (element: HTMLElement, init: MouseEventInit = {}): boolean => {
      const event = new MouseEvent('click', { bubbles: true, cancelable: true, ...init });
      (element.querySelector('[data-store-section="t"] a') as HTMLElement).dispatchEvent(event);
      return event.defaultPrevented;
    };
    expect(click(await render([createSection('text', 't')], true))).toBe(true);
    expect(navigate).not.toHaveBeenCalled();

    const store = await render([createSection('text', 't')], false);
    expect(click(store)).toBe(true);
    expect(navigate).toHaveBeenCalledWith('/store');
    // Con Ctrl el navegador la abre en otra pestaña.
    expect(click(store, { ctrlKey: true })).toBe(false);

    const away = {
      ...createSection('text', 't'),
      settings: { ...createSection('text', 't').settings, buttonHref: 'https://example.com' },
    };
    expect(click(await render([away], false))).toBe(false);
    expect(navigate).toHaveBeenCalledTimes(1);
  });


  it('scrolls the home to the top when the brand is clicked on home', async () => {
    const scroll = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    const element = await render([createSection('header', 'header')], false);
    const brand = element.querySelector<HTMLAnchorElement>('.sa-site-header-brand');
    expect(brand).not.toBeNull();
    brand?.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
    expect(scroll).toHaveBeenCalledWith(expect.objectContaining({ top: 0 }));
    scroll.mockRestore();
  });

  it('navigates to home and scrolls to the top when the brand is clicked on another route', async () => {
    const router = TestBed.inject(Router);
    const current = vi.spyOn(router, 'url', 'get').mockReturnValue('/store');
    const navigate = vi.spyOn(router, 'navigateByUrl').mockResolvedValue(true);
    const scroll = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    const element = await render([createSection('header', 'header')], false);
    element
      .querySelector<HTMLAnchorElement>('.sa-site-header-brand')
      ?.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
    await Promise.resolve();
    expect(navigate).toHaveBeenCalledWith('/home');
    expect(scroll).toHaveBeenCalledWith(expect.objectContaining({ top: 0 }));
    current.mockRestore();
    navigate.mockRestore();
    scroll.mockRestore();
  });
});
