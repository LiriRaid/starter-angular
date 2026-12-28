import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';

import { AccountService, RETURN_KEY, type Customer } from '@shared/account/account.service';
import { CartService } from '@shared/cart/cart.service';
import { CartProductsService } from '@shared/cart/cart-products.service';
import { OrdersService } from '@shared/orders/orders.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { sanitizeStoreDocument } from '@shared/storefront/store-document';
import { Checkout } from './checkout';

describe('Checkout', () => {
  const design = sanitizeStoreDocument({}).storeDesign;
  const store = { design: signal(design), look: signal({ theme: design.theme, mode: 'light', palette: { primary: [], surface: [] } }), setMode: vi.fn() };
  const customer = signal<Customer | null | undefined>(null);
  const account = { customer, start: vi.fn(async () => undefined) };
  const profile = { name: 'Ana López', phone: '555-010-0123', region: 'Centro', city: 'Ciudad Norte', address: 'Calle Uno 23' };
  const orders = {
    products: vi.fn(async () => [{ id: 'p1', name: 'Blusa', price: 250, images: [], sizes: [{ size: 'S', stock: 3 }] }]),
    addresses: vi.fn(async (): Promise<Record<string, unknown>[]> => [{ ...profile, id: 'a1', isDefault: true }]),
    saveAddress: vi.fn(async (details: Record<string, string>) => [{ ...details, id: 'a2', isDefault: true }]),
    place: vi.fn(async () => ({ number: 1001 })),
  };

  const create = async () => {
    await TestBed.configureTestingModule({
      imports: [Checkout],
      providers: [
        provideRouter([]),
        { provide: StorefrontService, useValue: store },
        { provide: AccountService, useValue: account },
        { provide: OrdersService, useValue: orders },
        { provide: CartProductsService, useValue: orders },
      ],
    }).compileComponents();
    const cart = TestBed.inject(CartService);
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigate').mockResolvedValue(true);
    // Un clic en un enlace navega por aquí; sin rutas en la prueba, fallaría después de cerrarla.
    vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    const fixture = TestBed.createComponent(Checkout);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const button = (text: string) => Array.from(element.querySelectorAll('button')).find((entry) => entry.textContent?.trim() === text)!;
    const submit = async () => {
      button('Realizar pedido').click();
      await fixture.whenStable();
    };
    const write = (selector: string, value: string) => {
      const field = element.querySelector<HTMLInputElement>(selector)!;
      field.value = value;
      field.dispatchEvent(new Event('input'));
    };
    const fill = async () => {
      write('#profile-name', 'Ana López');
      write('#profile-phone', '5550100124');
      write('#profile-city', 'Ciudad Norte');
      write('#profile-address', 'Calle Uno 23');
      write('#profile-region', 'Centro');
      await fixture.whenStable();
    };
    return { fixture, cart, navigate, element, submit, button, fill };
  };

  beforeEach(() => {
    localStorage.clear();
    sessionStorage.clear();
    vi.clearAllMocks();
    customer.set({ id: 'u1', email: 'ana@example.test' });
  });

  it('pide iniciar sesión primero, y recuerda volver', async () => {
    customer.set(null);
    const { element, cart, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    expect(element.querySelector('form')).toBeNull();
    element.querySelector<HTMLButtonElement>('.checkout-signin button')!.click();
    expect(sessionStorage.getItem(RETURN_KEY)).toBe('/shopping-cart/checkout');
    expect(TestBed.inject(Router).navigateByUrl).toHaveBeenCalledWith('/sign-in');
  });

  it('muestra cada prenda del pedido con su foto', async () => {
    orders.products.mockResolvedValueOnce([{ id: 'p1', name: 'Blusa', price: 250, images: ['https://cdn.test/blusa.webp'], sizes: [{ size: 'S', stock: 3 }] }] as never);
    const { cart, element, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    await vi.waitFor(() => expect(element.querySelector('ul[aria-label="Productos"] img')).not.toBeNull());
    expect(element.querySelector('ul[aria-label="Productos"] img')!.getAttribute('src')).toBe('https://cdn.test/blusa.webp');
    expect(element.querySelector('ul[aria-label="Productos"] li')!.textContent).toContain('Variante S');
  });

  const written = { name: 'Ana López', phone: '+1 555 010 0124', region: 'Centro', city: 'Ciudad Norte', address: 'Calle Uno 23' };

  it('guarda una dirección sin pedir, con el teléfono con el código del país', async () => {
    orders.addresses.mockResolvedValueOnce([]);
    const { element, cart, fixture, button, fill } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    expect(element.querySelector('.checkout-columns')!.children).toHaveLength(2);
    await fill();
    button('Guardar dirección').click();
    element.querySelector('form')!.dispatchEvent(new Event('submit'));
    await fixture.whenStable();
    expect(orders.saveAddress).toHaveBeenCalledWith(written, null);
    expect(orders.place).not.toHaveBeenCalled();
  });

  it('conserva lo escrito y pide con ello, cuando el formulario sigue abierto', async () => {
    orders.addresses.mockResolvedValueOnce([]);
    const { cart, fixture, submit, fill } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    await fill();
    await submit();
    expect(orders.saveAddress).toHaveBeenCalledWith(written, null);
    expect(orders.place).toHaveBeenCalledWith(written, [{ productId: 'p1:S', quantity: 1 }]);
  });

  it('confirma el pedido a la dirección principal', async () => {
    const { cart, element, submit, navigate, fixture } = await create();
    cart.add('p1:S', 2);
    await fixture.whenStable();
    expect(element.querySelector('#profile-city')).toBeNull();
    expect(element.querySelector('.address-card.is-picked')!.textContent).toContain('Calle Uno 23');
    await submit();
    // El teléfono guardado sin código sale con el del país por defecto (`DEFAULT_PHONE_COUNTRY`).
    expect(orders.place).toHaveBeenCalledWith({ ...profile, phone: '+1 555 010 0123' }, [{ productId: 'p1:S', quantity: 2 }]);
    expect(cart.count()).toBe(0);
    expect(navigate).toHaveBeenCalledWith(['/orders'], { queryParams: { order: 1001 } });
  });

  it('lo envía a la dirección elegida en su lugar', async () => {
    orders.addresses.mockResolvedValueOnce([{ ...profile, id: 'a1', isDefault: true }, { ...profile, address: 'Oficina, piso 2', id: 'a2', isDefault: false }]);
    const { cart, element, submit, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    element.querySelectorAll<HTMLInputElement>('.address-radio')[1]!.click();
    await fixture.whenStable();
    await submit();
    expect(orders.place).toHaveBeenCalledWith({ ...profile, address: 'Oficina, piso 2', phone: '+1 555 010 0123' }, [{ productId: 'p1:S', quantity: 1 }]);
  });

  it('lo envía a la dirección elegida aun con otra abierta para editar', async () => {
    orders.addresses.mockResolvedValueOnce([{ ...profile, id: 'a1', isDefault: true }, { ...profile, address: 'Oficina, piso 2', id: 'a2', isDefault: false }]);
    const { cart, element, submit, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    element.querySelector<HTMLButtonElement>('button[aria-label="Editar dirección"]')!.click();
    await fixture.whenStable();
    element.querySelectorAll<HTMLInputElement>('.address-radio')[1]!.click();
    await fixture.whenStable();
    await submit();
    expect(orders.saveAddress).not.toHaveBeenCalled();
    expect(orders.place).toHaveBeenCalledWith({ ...profile, address: 'Oficina, piso 2', phone: '+1 555 010 0123' }, [{ productId: 'p1:S', quantity: 1 }]);
  });

  it('deja completar un nombre de cuenta de una sola letra', async () => {
    customer.set({ id: 'u1', email: 'ana@example.test', name: 'J' });
    orders.addresses.mockResolvedValueOnce([]);
    const { element, cart, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    expect(element.querySelector<HTMLInputElement>('#profile-name')!.readOnly).toBe(false);
  });

  it('no vuelve a leer los productos cuando solo cambia una cantidad', async () => {
    const { cart, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    orders.products.mockClear();
    cart.setQuantity('p1:S', 2);
    await fixture.whenStable();
    expect(orders.products).not.toHaveBeenCalled();
  });

  it('no confirma si falta un dato', async () => {
    orders.addresses.mockResolvedValueOnce([]);
    const { cart, element, submit, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    await submit();
    expect(orders.place).not.toHaveBeenCalled();
    expect(element.querySelector('[role="alert"]')?.textContent).toContain('nombre');
  });

  it('no confirma cuando no hay unidades suficientes, y dice cuáles', async () => {
    const { cart, element, submit, fixture } = await create();
    cart.add('p1:S', 5);
    await fixture.whenStable();
    expect(element.textContent).toContain('Solo quedan 3');
    await submit();
    expect(orders.place).not.toHaveBeenCalled();
  });

  it('muestra el motivo cuando se rechaza el pedido, y conserva el carrito', async () => {
    orders.place.mockRejectedValueOnce(new Error('Ya tienes 3 pedidos sin pagar.'));
    const { cart, element, submit, fixture } = await create();
    cart.add('p1:S', 1);
    await fixture.whenStable();
    await submit();
    expect(element.querySelector('[role="alert"]')?.textContent).toContain('3 pedidos');
    expect(cart.count()).toBe(1);
  });
});
