import { TestBed } from '@angular/core/testing';
import { signal } from '@angular/core';
import { AccountService } from '@shared/account/account.service';
import { CatalogSource } from '@shared/catalog/catalog.source';
import { provideRouter } from '@angular/router';

import { OrdersService, type Order } from '@shared/orders/orders.service';
import { MyOrders } from '@shared/store-sections/account/store-orders';
import { provideStoreAccount } from '@shared/account/store-account';

describe('MyOrders', () => {
  const order = (patch: Partial<Order>): Order => ({
    id: 'o1', number: 1001, status: 'pending', total: 500, email: 'a@b.co', name: 'Ana', phone: '1', region: 'Centro', city: 'SPS', address: 'x',
    createdAt: '2026-12-23T10:00:00Z', expiresAt: '2026-12-24T10:00:00Z', receiptPath: null, rejectionReason: null, cancelReason: null,
    items: [{ productId: 'p1', name: 'Blusa', size: 'S', image: '', unitPrice: 250, quantity: 2 }],
    ...patch,
  });
  const bankAccounts = [{ bank: 'Banco de ejemplo', kind: 'Ahorro', number: '123456', holder: 'Mi tienda' }];
  let list: Order[];
  const orders = {
    mine: vi.fn(async () => ({ orders: list, bankAccounts })),
    cancel: vi.fn(async () => order({ status: 'cancelled' })),
    uploadReceipt: vi.fn(async () => order({ status: 'review', receiptPath: 'u1/o1/a.jpg' })),
    receiptUrl: vi.fn(async () => 'https://files.test/r.jpg'),
    watch: vi.fn((listener: () => void) => ((change = listener), () => undefined)),
  };
  let change: () => void;

  const create = async () => {
    await TestBed.configureTestingModule({ imports: [MyOrders], providers: [provideRouter([]), provideStoreAccount(), { provide: OrdersService, useValue: orders }, { provide: AccountService, useValue: { customer: signal({ id: 'u1', email: 'a@b.co' }) } }, { provide: CatalogSource, useValue: { cartProducts: async () => [] } }] }).compileComponents();
    const fixture = TestBed.createComponent(MyOrders);
    await fixture.whenStable();
    const element: HTMLElement = fixture.nativeElement;
    const button = (text: string) => Array.from(element.querySelectorAll('button')).find((entry) => entry.textContent?.includes(text));
    return { fixture, element, button };
  };

  beforeEach(() => {
    vi.clearAllMocks();
    list = [order({})];
  });

  it('muestra la foto de cada prenda dentro del pedido abierto', async () => {
    list = [order({ items: [{ productId: 'p1', name: 'Blusa', size: 'S', image: 'https://cdn.test/blusa.webp', unitPrice: 250, quantity: 2 }] })];
    const { element } = await create();
    expect(element.querySelector('.orders-line img')?.getAttribute('src')).toBe('https://cdn.test/blusa.webp');
  });

  it('muestra lo que cuesta el envío cuando se fija, y el total con él', async () => {
    list = [order({ shippingCost: 80 })];
    const { element } = await create();
    expect(element.textContent).toContain('Envío: $ 80.00');
    expect(element.textContent).toContain('$ 580.00');
    expect(element.textContent).not.toContain('El envío se cobra aparte');
  });

  it('muestra las cuentas junto al envío de un pedido aprobado, y no pide nada de uno cancelado', async () => {
    list = [order({ status: 'approved', shippingCost: 80 })];
    const { element, fixture } = await create();
    fixture.componentRef.setInput('placed', '1001');
    await fixture.whenStable();
    expect(element.textContent).toContain('123456');
    list = [order({ status: 'cancelled', shippingCost: 80 })];
    change();
    await vi.waitFor(() => expect(element.querySelector('[data-status="cancelled"]')).not.toBeNull());
    expect(element.textContent).not.toContain('al recibirlo');
    expect(element.textContent).not.toContain('El envío se cobra aparte');
  });

  it('muestra dónde pagar y deja subir el comprobante mientras espera', async () => {
    const { element, fixture } = await create();
    expect(element.textContent).toContain('Pedido #1001');
    expect(element.textContent).toContain('Sin pagar');
    expect(element.textContent).toContain('Banco de ejemplo');
    expect(element.textContent).toContain('123456');
    const input = element.querySelector<HTMLInputElement>('input[type="file"]')!;
    const file = new File(['x'], 'r.jpg', { type: 'image/jpeg' });
    Object.defineProperty(input, 'files', { value: [file] });
    input.dispatchEvent(new Event('change'));
    await fixture.whenStable();
    expect(orders.uploadReceipt).toHaveBeenCalledWith('o1', file);
    expect(element.textContent).toContain('En revisión');
    expect(element.querySelector('input[type="file"]')).toBeNull();
  });

  it('pide el comprobante del pedido recién hecho solo mientras está sin pagar', async () => {
    const { element, fixture } = await create();
    fixture.componentRef.setInput('placed', '1001');
    await fixture.whenStable();
    expect(element.textContent).toContain('Recibimos tu pedido #1001');
    const input = element.querySelector<HTMLInputElement>('input[type="file"]')!;
    Object.defineProperty(input, 'files', { value: [new File(['x'], 'r.jpg', { type: 'image/jpeg' })] });
    input.dispatchEvent(new Event('change'));
    await fixture.whenStable();
    expect(element.textContent).not.toContain('Recibimos tu pedido #1001');
  });

  it('lista los pedidos en una tabla, muestra el comprobante ya enviado y los vuelve a leer cuando cambian', async () => {
    list = [order({ status: 'review', receiptPath: 'u1/o1/a.jpg' }), order({ id: 'o2', number: 1002, status: 'approved' })];
    const { element, fixture } = await create();
    await vi.waitFor(() => expect(element.querySelector('img[alt="Tu comprobante"]')?.getAttribute('src')).toBe('https://files.test/r.jpg'));
    expect(element.querySelector('table')).not.toBeNull();
    expect(element.querySelector('[data-status="approved"]')?.textContent).toContain('Aprobado');
    list = [order({ status: 'approved' })];
    change();
    await fixture.whenStable();
    await vi.waitFor(() => expect(element.querySelector('[data-status="review"]')).toBeNull());
  });

  it('conserva la lista en pantalla cuando falla volver a leerla', async () => {
    const { element, fixture } = await create();
    orders.mine.mockRejectedValueOnce(new Error('sin red'));
    change();
    await fixture.whenStable();
    expect(element.textContent).toContain('Pedido #1001');
    expect(element.textContent).not.toContain('No pudimos leer');
  });

  it('cancela solo tras una segunda pulsación', async () => {
    const { button, fixture, element } = await create();
    button('Cancelar pedido')!.click();
    await fixture.whenStable();
    expect(orders.cancel).not.toHaveBeenCalled();
    button('Sí, cancelar')!.click();
    await fixture.whenStable();
    expect(orders.cancel).toHaveBeenCalledWith('o1');
    expect(element.textContent).toContain('Cancelado');
  });

  it('dice por qué se rechazó un comprobante y por qué se canceló un pedido, sin acciones en los cerrados', async () => {
    list = [order({ status: 'rejected', rejectionReason: 'No se lee el monto' }), order({ id: 'o2', number: 1002, status: 'cancelled', cancelReason: 'expired' }), order({ id: 'o3', number: 1003, status: 'approved' })];
    const { element } = await create();
    expect(element.textContent).toContain('No se lee el monto');
    expect(element.textContent).toContain('No se subió el comprobante a tiempo');
    expect(element.querySelectorAll('input[type="file"]')).toHaveLength(1);
  });

  it('dice que aún no hay ninguno', async () => {
    list = [];
    const { element } = await create();
    expect(element.textContent).toContain('Todavía no tienes pedidos');
  });
});
