import { signal } from '@angular/core';
import { DEFAULT_PHONE_COUNTRY } from '@shared/utils/format-phone-number';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { ActivatedRoute, convertToParamMap } from '@angular/router';

import { OrdersService, type AdminOrder } from '@shared/orders/orders.service';
import { SessionService } from '@core/session/session.service';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SaTable } from '@shared/components';
import { AlertService } from '@shared/services/alert.service';
import { Orders } from './orders';

describe('Orders', () => {
  const order = (patch: Partial<AdminOrder> = {}): AdminOrder => ({
    id: 'o1', number: 1001, status: 'review', total: 500, email: 'ana@example.test', name: 'Ana López', phone: '555-0100', region: 'Centro', city: 'Ciudad Norte', address: 'Barrio 1',
    createdAt: '2026-12-23T10:00:00Z', expiresAt: null, receiptPath: 'u/o1/a.jpg', receiptUploadedAt: null, rejectionReason: null, cancelReason: null,
    items: [{ name: 'Blusa', size: 'S', image: '', unitPrice: 250, quantity: 2 }],
    ...patch,
  });
  const orders = {
    list: vi.fn(async (_status: string, _page: number) => ({ items: [order()], total: 1, inReview: 1 })),
    review: vi.fn(async () => undefined),
    cancel: vi.fn(async () => undefined),
    setShipping: vi.fn(async () => undefined),
    receiptUrl: vi.fn(async () => 'https://files.test/r.jpg'),
    watchReceipts: vi.fn(() => () => undefined),
  };
  const permissions = signal(['orders.read', 'orders.manage']);
  const session = { hasPermission: (code: string) => permissions().includes(code) };
  let query: Record<string, string>;

  const create = async () => {
    await TestBed.configureTestingModule({
      imports: [Orders],
      providers: [
        { provide: OrdersService, useValue: orders },
        { provide: SessionService, useValue: session },
        { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap(query) } } },
      ],
    }).compileComponents();
    const fixture = TestBed.createComponent(Orders);
    await fixture.whenStable();
    const find = (text: string) => Array.from(document.querySelectorAll('button')).find((button) => ` ${(button.getAttribute('aria-label') ?? button.textContent ?? '').trim()} `.includes(` ${text} `));
    const press = async (text: string) => {
      find(text)!.click();
      await fixture.whenStable();
    };
    return { fixture, element: fixture.nativeElement as HTMLElement, find, press };
  };

  beforeEach(() => {
    vi.clearAllMocks();
    permissions.set(['orders.read', 'orders.manage']);
    query = {};
  });

  it('lista los pedidos con su nombre nuevo, y filtra por estado', async () => {
    const { element, press } = await create();
    expect(element.querySelector('h1')?.textContent).toContain('Órdenes');
    expect(element.textContent).toContain('1001');
    expect(element.textContent).toContain('En revisión');
    await press('Por revisar');
    expect(orders.list).toHaveBeenLastCalledWith('review', 0, 10);
  });

  it('dibuja diez filas mientras la API no ha dicho cuántos hay', async () => {
    orders.list.mockReturnValueOnce(new Promise(() => {}));
    await TestBed.configureTestingModule({ imports: [Orders], providers: [{ provide: OrdersService, useValue: orders }, { provide: SessionService, useValue: session }, { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({}) } } }] }).compileComponents();
    const fixture = TestBed.createComponent(Orders);
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr')).toHaveLength(10);
  });

  it('dibuja el total, el estado y la fecha anunciados de cada fila en carga', async () => {
    orders.list.mockReturnValueOnce(new Promise(() => {}));
    await TestBed.configureTestingModule({ imports: [Orders], providers: [{ provide: OrdersService, useValue: orders }, { provide: SessionService, useValue: session }, { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({}) } } }] }).compileComponents();
    TestBed.inject(SkeletonHintsStore).set({ orders: { rows: 1, 'rows:0:number': 100, 'rows:0:name': 500, 'rows:0:total': 450, 'rows:0:status': 3, 'rows:0:createdAt': Date.parse('2026-12-25T18:00:00Z'), 'rows:0:store': 1 } });
    const fixture = TestBed.createComponent(Orders);
    fixture.detectChanges();
    const text = (fixture.nativeElement as HTMLElement).querySelector('tbody tr')!.textContent!;
    for (const shown of [`${CURRENCY_SYMBOL} 450.00`, 'Aprobado', '25/12/2026', 'Cobrada en persona']) expect(text).toContain(shown);
  });

  it('arranca con diez filas y pide tantas como se elijan', async () => {
    const { fixture } = await create();
    expect(orders.list).toHaveBeenLastCalledWith('', 0, 10);
    const table = fixture.debugElement.query(By.directive(SaTable)).componentInstance as SaTable;
    expect(table.pageOptions()).toEqual([10, 25, 50]);
    table.setPageSize(50);
    await fixture.whenStable();
    expect(orders.list).toHaveBeenLastCalledWith('', 0, 50);
  });

  it('pide al servidor páginas contadas desde cero', async () => {
    orders.list.mockResolvedValue({ items: [order()], total: 50, inReview: 1 });
    const { fixture } = await create();
    const table = fixture.debugElement.query(By.directive(SaTable)).componentInstance as SaTable;
    table.nextPage();
    await fixture.whenStable();
    expect(orders.list).toHaveBeenLastCalledWith('', 1, 10);
    table.prevPage();
    await fixture.whenStable();
    expect(orders.list).toHaveBeenLastCalledWith('', 0, 10);
  });

  it('conserva la lista del último filtro pulsado, aunque una respuesta anterior llegue después', async () => {
    const { element, press, fixture } = await create();
    let late!: (value: { items: AdminOrder[]; total: number; inReview: number }) => void;
    orders.list.mockImplementationOnce(() => new Promise((resolve) => (late = resolve)));
    await press('Todas');
    orders.list.mockResolvedValueOnce({ items: [order({ number: 2002 })], total: 1, inReview: 1 });
    await press('Por revisar');
    late({ items: [order({ number: 3003 })], total: 40, inReview: 1 });
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.textContent).toContain('2002');
    expect(element.textContent).not.toContain('3003');
  });

  it('vuelve una página atrás cuando sale de ella su último pedido', async () => {
    orders.list.mockImplementation(async (_status: string, page: number) => ({ items: page === 0 ? [order()] : [], total: 20, inReview: 1 }));
    const { fixture } = await create();
    const table = fixture.debugElement.query(By.directive(SaTable)).componentInstance as SaTable;
    orders.list.mockClear();
    (fixture.componentInstance as unknown as { goTo: (page: number, size: number) => void }).goTo(1, 10);
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(orders.list).toHaveBeenLastCalledWith('', 0, 10);
    expect(table).toBeTruthy();
    orders.list.mockImplementation(async () => ({ items: [order()], total: 1, inReview: 1 }));
  });

  it('dice dentro del pedido que el comprobante no se abrió, deja intentarlo de nuevo y no aprueba a ciegas', async () => {
    orders.receiptUrl.mockRejectedValueOnce(new Error('No se pudo abrir el comprobante.'));
    const { press, find } = await create();
    await press('Ver el pedido #1001');
    const dialog = document.querySelector('[role="dialog"], dialog')!;
    expect(dialog.textContent).toContain('No se pudo abrir el comprobante.');
    expect((find('Aprobar') as HTMLButtonElement).disabled).toBe(true);
    await press('Reintentar');
    expect(document.querySelector('img[alt="Comprobante"]')).not.toBeNull();
    expect((find('Aprobar') as HTMLButtonElement).disabled).toBe(false);
  });

  it('muestra la foto de cada producto del pedido', async () => {
    const photo = 'https://cdn.ejemplo.com/product-images/tops/a.webp';
    orders.list.mockResolvedValueOnce({ items: [order({ items: [{ name: 'Blusa', size: 'S', image: photo, unitPrice: 250, quantity: 1 }] })], total: 1, inReview: 1 });
    const { press } = await create();
    await press('Ver el pedido #1001');
    expect(document.querySelector(`img[src="${photo}"]`)).not.toBeNull();
  });

  it('guarda lo que cuesta el envío de un pedido, y eso avisa al cliente', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ status: 'approved' })], total: 1, inReview: 0 });
    const { fixture, press } = await create();
    await press('Ver el pedido #1001');
    const field = document.querySelector<HTMLInputElement>('#order-shipping')!;
    field.value = '80';
    field.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    await press('Guardar y avisar');
    expect(orders.setShipping).toHaveBeenCalledWith('o1', 80);
  });

  it('muestra cada prenda de un pedido con su foto', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ items: [{ name: 'Blusa', size: 'S', image: 'https://cdn.test/blusa.webp', unitPrice: 250, quantity: 2 }] })], total: 1, inReview: 1 });
    const { press } = await create();
    await press('Ver el pedido #1001');
    expect(document.querySelector('img[src="https://cdn.test/blusa.webp"]')).not.toBeNull();
  });

  it('pinta cada estado con su color y el teléfono con la bandera de su país', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ status: 'approved', phone: '+1 555 010 0123' })], total: 1, inReview: 0 });
    const { press, element } = await create();
    expect(element.querySelector('[data-status="approved"]')?.textContent).toContain('Aprobad');
    await press('Ver el pedido #1001');
    const dialog = document.querySelector('[role="dialog"], dialog')!;
    expect(dialog.querySelector('[data-status="approved"]')).not.toBeNull();
    expect(dialog.querySelector('use')?.getAttribute('href')).toBe('assets/flags-sprite.svg#fi-us');
    expect(dialog.textContent).toContain('+1 555 010 0123');
  });

  it('presenta por separado al cliente, la entrega y las prendas, con el teléfono como se marca', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ phone: '5550100123' })], total: 1, inReview: 1 });
    const { press } = await create();
    await press('Ver el pedido #1001');
    const dialog = document.querySelector('[role="dialog"], dialog')!;
    expect(Array.from(dialog.querySelectorAll('h3')).map((title) => title.textContent!.trim())).toEqual(['Cliente', 'Entrega', 'Productos', 'Envío']);
    expect(dialog.textContent).toContain('+1 555 010 0123');
    expect(dialog.querySelector('use')!.getAttribute('href')).toBe(`assets/flags-sprite.svg#fi-${DEFAULT_PHONE_COUNTRY.iso2}`);
  });

  it('abre un pedido con su comprobante y lo aprueba, después vuelve a leer la lista', async () => {
    const { press } = await create();
    await press('Ver el pedido #1001');
    expect(orders.receiptUrl).toHaveBeenCalledWith('u/o1/a.jpg');
    expect(document.body.textContent).toContain('Barrio 1');
    expect(document.querySelector<HTMLImageElement>('img[alt="Comprobante"]')?.src).toContain('files.test');
    orders.list.mockClear();
    await press('Aprobar');
    expect(orders.review).toHaveBeenCalledWith('o1', true, '');
    expect(orders.list).toHaveBeenCalled();
  });

  it('rechaza con el motivo escrito', async () => {
    const { press, fixture } = await create();
    await press('Ver el pedido #1001');
    const reason = document.querySelector<HTMLTextAreaElement>('#order-reason')!;
    expect(reason.closest('sa-textarea')).not.toBeNull();
    reason.value = 'No se lee el monto';
    reason.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    await press('Rechazar');
    expect(orders.review).toHaveBeenCalledWith('o1', false, 'No se lee el monto');
  });

  it('cancela solo tras confirmar', async () => {
    const { press } = await create();
    await press('Ver el pedido #1001');
    await press('Cancelar pedido');
    expect(orders.cancel).not.toHaveBeenCalled();
    await press('Sí, cancelar');
    expect(orders.cancel).toHaveBeenCalledWith('o1');
  });

  it('dice que se anuló una venta en tienda, no que se canceló un pedido', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ channel: 'store', status: 'approved' })], total: 1, inReview: 0 });
    const { press } = await create();
    const said = vi.spyOn(TestBed.inject(AlertService), 'showSuccess');
    await press('Ver el pedido #1001');
    await press('Anular venta');
    await press('Sí, anular');
    expect(said).toHaveBeenCalledWith('Venta anulada', 'Pedido #1001');
  });

  it('no ofrece cambios a quien solo puede leer', async () => {
    permissions.set(['orders.read']);
    const { press, find } = await create();
    await press('Ver el pedido #1001');
    expect(find('Aprobar')).toBeUndefined();
    expect(find('Cancelar pedido')).toBeUndefined();
  });

  it('muestra el estado de cada pedido en una etiqueta con su color e icono', async () => {
    const { element } = await create();
    const chip = element.querySelector<HTMLElement>('td[data-field="status"] sa-chip')!;
    expect([chip.getAttribute('data-status'), chip.style.getPropertyValue('--sa-chip-color'), !!chip.querySelector('sa-icon')]).toEqual(['review', '#0ea5e9', true]);
  });

  it('abre directamente el pedido al que apunta una notificación', async () => {
    query = { order: 'o1', status: 'review' };
    await create();
    expect(orders.list).toHaveBeenCalledWith('review', 0, 10);
    expect(document.body.textContent).toContain('Barrio 1');
  });

  it('abre el pedido de un aviso aunque esté en una página posterior de su filtro', async () => {
    query = { order: 'o9', status: 'approved' };
    const page = (patch: Partial<AdminOrder>) => ({ items: [order({ status: 'approved', ...patch })], total: 21, inReview: 0 });
    orders.list.mockResolvedValueOnce(page({})).mockResolvedValueOnce(page({ id: 'o9', number: 900, address: 'Barrio 9' }));
    const { fixture } = await create();
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    // Primero la página de la tabla y luego, al no estar, por tandas grandes.
    expect(orders.list.mock.calls).toEqual([['approved', 0, 10], ['approved', 0, 50]]);
    expect(document.body.textContent).toContain('Barrio 9');
  });

  it('resume los pedidos de cada estado sobre la lista', async () => {
    orders.list.mockResolvedValueOnce({ items: [order()], total: 1, inReview: 1, summary: { review: 1, pending: 2, approved: 3, rejected: 1, cancelled: 4, reviewAmount: 500, approvedAmount: 900 } } as never);
    const { element } = await create();
    expect(Array.from(element.querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '))).toEqual([`Por revisar | 1 | ${CURRENCY_SYMBOL} 500.00 en espera`, 'Sin pagar | 2 | Con unidades apartadas', `Aprobadas | 3 | ${CURRENCY_SYMBOL} 900.00 vendidos`, 'Rechazadas y canceladas | 5 | 4 canceladas']);
  });
});
