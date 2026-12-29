import { signal } from '@angular/core';
import { provideHttpData } from '../../../data.providers';
import { TestBed } from '@angular/core/testing';

import { createSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { StoreShopMemory } from '@shared/store-sections/store-shop-memory';
import { NO_FILTERS, STORE_PRODUCTS } from '@shared/store-sections/store-products';
import { StorePreview } from './store-preview';

// jsdom no trae `show` ni `close` del `<dialog>`; el `sa-drawer` los usa.
beforeAll(() => {
  HTMLDialogElement.prototype.show ??= function (this: HTMLDialogElement) {
    this.setAttribute('open', '');
  };
  HTMLDialogElement.prototype.close ??= function (this: HTMLDialogElement) {
    this.removeAttribute('open');
    this.dispatchEvent(new Event('close'));
  };
});

describe('StorePreview, como la tienda', () => {
  // El catálogo de estas pruebas es el adaptador HTTP: `fetch` contesta como tu API.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpData()] }));
  const pages = signal([{ id: 'home', name: 'Inicio', slug: 'home' }]);
  const design = { pages, activePageId: signal('home'), selectPage: vi.fn(), setImageFocus: vi.fn() };
  const header = createSection('header', 'header');
  const sections = [{ ...header, settings: { ...header.settings, showCart: true, showAccount: true } }];

  const create = async (navigable = true) => {
    await TestBed.configureTestingModule({ imports: [StorePreview], providers: [{ provide: StoreDesignService, useValue: design }, { provide: STORE_PRODUCTS, useValue: signal([]) }] }).compileComponents();
    const fixture = TestBed.createComponent(StorePreview);
    fixture.componentRef.setInput('sections', sections);
    fixture.componentRef.setInput('navigable', navigable);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const press = async (label: string) => {
      element.querySelector<HTMLButtonElement>(`.sa-site-header-actions button[aria-label="${label}"]`)!.click();
      await fixture.whenStable();
    };
    return { fixture, element, press };
  };

  it('muestra la página de cuenta de la tienda cuando se pulsa su botón', async () => {
    const { element, press, fixture } = await create();
    await press('Tu cuenta');
    expect(element.querySelector('__PREFIX__-store-profile-view')!.textContent).toContain('clienta@ejemplo.com');
    // Volver a una página por el header cierra la cuenta.
    fixture.componentInstance.navigate('/home');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-profile-view')).toBeNull();
  });

  it('dibuja cada pantalla de la tienda con datos de ejemplo, con los mismos componentes que usa la tienda', async () => {
    const { element, fixture } = await create();
    for (const [path, selector, text] of [
      ['/sign-in', '__PREFIX__-store-sign-in', 'Continuar con Google'],
      ['/profile/maria', '__PREFIX__-store-profile-view', 'Mis pedidos'],
      ['/orders', '__PREFIX__-store-orders-view', 'Pedido #1'],
      ['/shopping-cart/checkout', '__PREFIX__-store-checkout-view', 'Producto de muestra'],
    ] as const) {
      fixture.componentInstance.navigate(path);
      await fixture.whenStable();
      expect(element.querySelector(selector)!.textContent).toContain(text);
      // Solo «Entrar» va en el centro, como en la tienda.
      expect(element.querySelector('.store-page-body')!.hasAttribute('data-centered')).toBe(path === '/sign-in');
    }
  });

  it('abre la página de una prenda con otras para llevar, y su camino vuelve al diseño', async () => {
    const garment = (id: string, name: string) => ({ id, name, description: 'Fresca.', price: 300, brand: null, category: 'Mujer', type: 'Blusas', images: [], featured: false, likes: 0, sizes: [{ size: 'M', stock: 1 }] });
    TestBed.overrideProvider(STORE_PRODUCTS, { useValue: signal([garment('a', 'Blusa azul'), garment('b', 'Blusa rosa')]) });
    const { element, fixture } = await create();
    // Así llega el clic sobre el enlace de una tarjeta.
    fixture.componentInstance.navigate('/product/a');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-product-view h1')?.textContent).toContain('Blusa azul');
    expect(element.querySelector('.product-related')?.textContent).toContain('Blusa rosa');
    fixture.componentInstance.navigate('/home');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-product-view')).toBeNull();
  });

  it('devuelve a la tienda desde una prenda, y olvida dónde estaba el visitante al ir a otra página', async () => {
    const garment = { id: 'a', name: 'Blusa azul', description: '', price: 300, brand: null, category: 'Mujer', type: 'Blusas', images: [], featured: false, likes: 0, createdAt: '2026-12-23', sizes: [{ size: 'M', stock: 1 }] };
    TestBed.overrideProvider(STORE_PRODUCTS, { useValue: signal([garment]) });
    const { element, fixture } = await create();
    const memory = fixture.debugElement.injector.get(StoreShopMemory);
    memory.keep('shop', { filters: NO_FILTERS, page: 1, result: null });
    fixture.componentInstance.navigate('/product/a');
    await fixture.whenStable();
    const back = element.querySelector<HTMLAnchorElement>('a.product-back')!;
    expect(back.textContent).toContain('Volver a Tienda');
    expect(memory.recall('shop')?.page).toBe(1);
    // Como en la tienda, irse a una marca o a la cuenta también olvida.
    for (const elsewhere of ['/brand/Panda', '/sign-in']) {
      memory.keep('shop', { filters: NO_FILTERS, page: 1, result: null });
      fixture.componentInstance.navigate(elsewhere);
      await fixture.whenStable();
      expect(memory.recall('shop')).toBeUndefined();
    }
    memory.keep('shop', { filters: NO_FILTERS, page: 1, result: null });
    // Así cambia de página el editor.
    design.activePageId.set('about');
    await fixture.whenStable();
    expect(memory.recall('shop')).toBeUndefined();
    design.activePageId.set('home');
  });

  it('abre desde una prenda la página de una marca, solo con sus prendas', async () => {
    const garment = (id: string, name: string, brand: string) => ({ id, name, description: '', price: 300, brand, category: 'Mujer', type: 'Pantalones', images: [], featured: false, likes: 0, createdAt: '2026-12-23', sizes: [{ size: 'M', stock: 1 }] });
    TestBed.overrideProvider(STORE_PRODUCTS, { useValue: signal([garment('a', 'Jeans azul', 'Panda'), garment('b', 'Blusa rosa', 'Lovito')]) });
    const { element, fixture } = await create();
    fixture.componentInstance.navigate('/product/a');
    await fixture.whenStable();
    element.querySelector<HTMLAnchorElement>('a.product-brand')!.click();
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-brand-view h1')?.textContent?.trim()).toBe('Panda');
    expect(element.querySelector('__PREFIX__-store-product-view')).toBeNull();
    expect(element.querySelector('__PREFIX__-store-brand-view')?.textContent).not.toContain('Blusa rosa');
    fixture.componentInstance.navigate('/product/a');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-brand-view')).toBeNull();
    fixture.componentInstance.navigate('/home');
  });

  it('abre la cuenta desde la página de una marca, y toma un enlace con un % suelto tal como está escrito', async () => {
    const { element, press, fixture } = await create();
    fixture.componentInstance.navigate('/brand/100%');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-brand-view h1')?.textContent?.trim()).toBe('100%');
    await press('Tu cuenta');
    expect(element.querySelector('__PREFIX__-store-profile-view')).not.toBeNull();
    expect(element.querySelector('__PREFIX__-store-brand-view')).toBeNull();
    fixture.componentInstance.navigate('/home');
  });

  it('abre una prenda por la dirección formada con su nombre', async () => {
    const garment = { id: 'a', slug: 'blusa-azul', name: 'Blusa azul', description: '', price: 300, brand: null, category: 'Mujer', type: 'Blusas', images: [], featured: false, likes: 0, createdAt: '2026-12-23', sizes: [{ size: 'M', stock: 1 }] };
    TestBed.overrideProvider(STORE_PRODUCTS, { useValue: signal([garment]) });
    const { element, fixture } = await create();
    fixture.componentInstance.navigate('/product/blusa-azul');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-product-view h1')?.textContent).toContain('Blusa azul');
    fixture.componentInstance.navigate('/home');
  });

  it('sale de la página de cuenta cuando se elige otra página en el editor', async () => {
    const { element, press, fixture } = await create();
    await press('Tu cuenta');
    design.activePageId.set('store');
    await fixture.whenStable();
    expect(element.querySelector('__PREFIX__-store-profile-view')).toBeNull();
    design.activePageId.set('home');
  });

  it('abre el carrito de un visitante que no ha añadido nada en el panel de la tienda, dentro de la vista previa', async () => {
    const { element, press, fixture } = await create();
    await press('Carrito');
    const drawer = element.querySelector<HTMLDialogElement>('dialog.sa-drawer.store-cart-drawer')!;
    expect(drawer.classList).toContain('sa-drawer-right');
    expect(drawer.classList).toContain('sa-drawer--contained');
    expect(drawer.textContent).toContain('Tu carrito está vacío.');
    element.querySelector<HTMLButtonElement>('button[aria-label="Cerrar el carrito"]')!.click();
    // El cierre tarda lo que su animación: se espera a que el diálogo se vaya, sin fijar un tiempo.
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(element.querySelector('dialog')).toBeNull();
    }, { timeout: 5000 });
  });

  it('da al carrito toda la altura del marco en el que se muestra', async () => {
    const { element, press, fixture } = await create();
    const frame = document.createElement('div');
    frame.className = 'store-preview-frame';
    Object.defineProperty(frame, 'clientHeight', { value: 900 });
    frame.append(element);
    document.body.append(frame);
    await press('Carrito');
    await fixture.whenStable();
    expect(element.querySelector<HTMLElement>('.store-preview-window')!.style.height).toBe('900px');
    // Con el carrito abierto el marco no se desplaza; al cerrarlo, vuelve.
    expect(frame.style.overflow).toBe('hidden');
    element.querySelector<HTMLButtonElement>('button[aria-label="Cerrar el carrito"]')!.click();
    await fixture.whenStable();
    expect(frame.style.overflow).toBe('');
    frame.remove();
  });

  it('sigue al marco cuando cambia de tamaño con el carrito abierto, como de móvil a escritorio', async () => {
    let resized!: () => void;
    const stop = vi.fn();
    vi.stubGlobal('ResizeObserver', class {
      constructor(callback: () => void) {
        resized = callback;
      }
      observe = vi.fn();
      unobserve = vi.fn();
      disconnect = stop;
    });
    try {
      const { element, press, fixture } = await create();
      const frame = document.createElement('div');
      frame.className = 'store-preview-frame';
      let height = 844;
      Object.defineProperty(frame, 'clientHeight', { get: () => height });
      frame.append(element);
      document.body.append(frame);
      await press('Carrito');
      const window = () => element.querySelector<HTMLElement>('.store-preview-window')!;
      expect(window().style.height).toBe('844px');
      height = 1000;
      resized();
      await fixture.whenStable();
      expect(window().style.height).toBe('1000px');
      expect(element.querySelector<HTMLElement>('dialog.store-cart-drawer')!.style.getPropertyValue('--sa-drawer-width')).toBe('32rem');
      element.querySelector<HTMLButtonElement>('button[aria-label="Cerrar el carrito"]')!.click();
      await fixture.whenStable();
      expect(stop).toHaveBeenCalled();
      frame.remove();
    } finally {
      vi.unstubAllGlobals();
    }
  });

  it('no hace nada en una vista previa que no navega', async () => {
    const { element, press } = await create(false);
    await press('Tu cuenta');
    await press('Carrito');
    expect(element.querySelector('#account-email')).toBeNull();
    expect(element.textContent).not.toContain('Tu carrito está vacío.');
  });
});
