import { DeferBlockState, TestBed, type ComponentFixture } from '@angular/core/testing';
import { Router } from '@angular/router';

import { createSection, type StoreSection } from '@core/store-design/store-design';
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

  const drawn = (element: HTMLElement): (string | undefined)[] =>
    Array.from(element.querySelectorAll<HTMLElement>('[data-store-section]')).map(
      (node) => node.dataset['storeSection'],
    );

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
      createSection('newsletter', 'n'),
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
      'product-carousel',
      'collection-list',
      'featured-product',
      'newsletter',
    ] as const;
    const element = await render(types.map((type) => createSection(type, type)));
    for (const type of types) {
      expect(
        element.querySelector(`[data-store-section="${type}"]`)?.children.length,
        type,
      ).toBeGreaterThan(0);
    }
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
    const element = await render([createSection('newsletter', 'newsletter')], true);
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
      (element.querySelector('.store-page') as HTMLElement).style.getPropertyValue('--store-bg'),
    ).toBe('#fbfaf8');
    expect(section.classList).not.toContain('is-filled');
  });

  it('scopes SA component accents, button foregrounds and carets to the ecommerce section palette', async () => {
    await render([createSection('header', 'header')], true);
    const styles = Array.from(document.querySelectorAll('style'))
      .map((style) => style.textContent ?? '')
      .join('\n');
    expect(styles).toContain('--sa-primary-color: var(--store-control-accent)');
    expect(styles).toContain('--app-primary-button-bg: var(--store-control-accent)');
    expect(styles).toContain('--app-primary-button-disabled-text: var(--store-on-primary)');
    expect(styles).toContain('--app-caret-color: var(--store-control-accent)');
    expect(styles).toContain('--app-text-primary: var(--store-primary)');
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
    expect(navigate).toHaveBeenCalledWith('/tienda');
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
    const current = vi.spyOn(router, 'url', 'get').mockReturnValue('/tienda');
    const navigate = vi.spyOn(router, 'navigateByUrl').mockResolvedValue(true);
    const scroll = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    const element = await render([createSection('header', 'header')], false);
    element
      .querySelector<HTMLAnchorElement>('.sa-site-header-brand')
      ?.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
    await Promise.resolve();
    expect(navigate).toHaveBeenCalledWith('/');
    expect(scroll).toHaveBeenCalledWith(expect.objectContaining({ top: 0 }));
    current.mockRestore();
    navigate.mockRestore();
    scroll.mockRestore();
  });
});
