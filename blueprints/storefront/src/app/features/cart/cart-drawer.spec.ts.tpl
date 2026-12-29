import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';

import { CartService } from '@shared/cart/cart.service';
import { CartProductsService } from '@shared/cart/cart-products.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { sanitizeStoreDocument } from '@shared/storefront/store-document';
import { CartDrawer } from './cart-drawer';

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

describe('CartDrawer', () => {
  const design = sanitizeStoreDocument({}).storeDesign;
  const store = { look: signal({ theme: design.theme, mode: 'light', palette: { primary: [], surface: [] } }) };
  const products = [{ id: 'p1', name: 'Blusa', price: 250, images: [], sizes: [{ size: 'S', stock: 2 }] }];
  const orders = { products: vi.fn(async () => products) };
  const router = { navigateByUrl: vi.fn(async () => true) };

  const create = async () => {
    await TestBed.configureTestingModule({
      imports: [CartDrawer],
      providers: [{ provide: StorefrontService, useValue: store }, { provide: CartProductsService, useValue: orders }, { provide: Router, useValue: router }],
    }).compileComponents();
    const fixture = TestBed.createComponent(CartDrawer);
    const cart = TestBed.inject(CartService);
    await fixture.whenStable();
    const show = async () => {
      cart.open.set(true);
      await fixture.whenStable();
    };
    // El panel se monta sobre la página, fuera del componente.
    const element: HTMLElement = document.body;
    const button = (text: string) => Array.from(element.querySelectorAll('button')).find((entry) => (entry.getAttribute('aria-label') ?? entry.textContent ?? '').includes(text))!;
    return { fixture, cart, show, element, button };
  };

  beforeEach(() => {
    localStorage.clear();
    vi.clearAllMocks();
  });

  it('muestra la foto de la talla que se eligió', async () => {
    orders.products.mockResolvedValueOnce([{ id: 'p1', name: 'Blusa', price: 250, images: ['https://cdn.test/s.webp', 'https://cdn.test/m.webp'], sizes: [{ size: 'S', stock: 2 }, { size: 'M', stock: 2 }] }] as never);
    const { cart, show, element } = await create();
    cart.add('p1:M', 1);
    await show();
    await vi.waitFor(() => expect(Array.from(element.querySelectorAll('img')).some((image) => image.getAttribute('src')?.includes('m.webp'))).toBe(true));
  });

  it('lista lo que hay en el carrito con su precio y el total', async () => {
    const { cart, show, element } = await create();
    cart.add('p1:S', 2);
    await show();
    expect(element.textContent).toContain('Blusa');
    expect(element.textContent).toContain('Variante S');
    expect(element.textContent).toContain('500');
  });

  it('no deja que una línea pase de las existencias, y la quita al llegar a cero', async () => {
    const { cart, show, button, fixture } = await create();
    cart.add('p1:S', 2);
    await show();
    expect(button('Una más').disabled).toBe(true);
    button('Una menos').click();
    await fixture.whenStable();
    expect(cart.count()).toBe(1);
    button('Quitar').click();
    expect(cart.count()).toBe(0);
  });

  const soldOut = [{ id: 'p1', name: 'Blusa', price: 250, images: [], sizes: [{ size: 'S', stock: 0 }] }];

  it('dice que una prenda agotada está agotada, y no sigue hasta que se quita', async () => {
    orders.products.mockResolvedValueOnce(soldOut);
    const { cart, show, element, button, fixture } = await create();
    cart.add('p1:S', 1);
    await show();
    expect(element.textContent).toContain('Agotado');
    expect(element.textContent).toContain('Quita lo agotado o baja las unidades para continuar.');
    expect(button('Continuar').disabled).toBe(true);
    button('Quitar').click();
    await fixture.whenStable();
    expect(element.textContent).not.toContain('Agotado');
  });

  it('vuelve a leer las existencias cuando la página vuelve a verse', async () => {
    const { cart, show, element, fixture } = await create();
    cart.add('p1:S', 1);
    await show();
    expect(element.textContent).not.toContain('Agotado');
    orders.products.mockResolvedValueOnce(soldOut);
    document.dispatchEvent(new Event('visibilitychange'));
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.textContent).toContain('Agotado');
  });

  it('conserva lo que mostraba cuando falla volver a leer', async () => {
    const { cart, show, element, fixture } = await create();
    cart.add('p1:S', 1);
    await show();
    orders.products.mockRejectedValueOnce(new Error('sin señal'));
    document.dispatchEvent(new Event('visibilitychange'));
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.textContent).toContain('Blusa');
    expect(element.textContent).not.toContain('No pudimos leer los productos');
  });

  it('no llama agotada a una talla que la prenda ya no tiene', async () => {
    const { cart, show, element } = await create();
    cart.add('p1:XL', 1);
    await show();
    expect(element.textContent).toContain('Ya no está disponible');
    expect(element.textContent).not.toContain('Agotado');
  });

  it('lee los productos una vez al abrirse, no en cada cambio de cantidad', async () => {
    const { cart, show, button, fixture } = await create();
    cart.add('p1:S', 1);
    await show();
    orders.products.mockClear();
    button('Una más').click();
    await fixture.whenStable();
    expect(cart.count()).toBe(2);
    expect(orders.products).not.toHaveBeenCalled();
  });

  it('lee un producto añadido después en lugar de llamarlo no disponible mientras tanto', async () => {
    const { cart, show, element, fixture } = await create();
    cart.add('p1:S', 1);
    await show();
    orders.products.mockResolvedValue([...products, { id: 'p2', name: 'Falda', price: 100, images: [], sizes: [{ size: 'M', stock: 1 }] }]);
    cart.add('p2:M', 1);
    TestBed.tick();
    expect(element.textContent).not.toContain('Ya no está disponible');
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.textContent).toContain('Falda');
    orders.products.mockResolvedValue(products);
  });

  it('se abre en el panel de la aplicación desde la derecha, con los colores de la tienda', async () => {
    const { show, element } = await create();
    await show();
    const drawer = element.querySelector('dialog.sa-drawer')!;
    expect(drawer.classList).toContain('sa-drawer-right');
    expect(drawer.querySelector<HTMLElement>('.store-cart-drawer-content')!.style.getPropertyValue('--store-bg')).not.toBe('');
  });

  it('se cierra desde su botón y se va cuando ha terminado de salir', async () => {
    const { cart, show, button, element, fixture } = await create();
    await show();
    button('Cerrar el carrito').click();
    expect(cart.open()).toBe(false);
    await new Promise((resolve) => setTimeout(resolve, 400));
    await fixture.whenStable();
    expect(element.querySelector('dialog')).toBeNull();
  });

  it('dice que está vacío y no ofrece nada que confirmar', async () => {
    const { show, element } = await create();
    await show();
    expect(element.textContent).toContain('Tu carrito está vacío');
    expect(element.textContent).not.toContain('Continuar');
  });

  it('va a la página del pedido y se cierra', async () => {
    const { cart, show, button } = await create();
    cart.add('p1:S', 1);
    await show();
    button('Continuar').click();
    expect(router.navigateByUrl).toHaveBeenCalledWith('/shopping-cart/checkout');
    expect(cart.open()).toBe(false);
  });
});
