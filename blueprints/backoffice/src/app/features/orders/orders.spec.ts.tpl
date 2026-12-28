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
    const find = (text: string) => Array.from(document.querySelectorAll('button')).find((button) => (button.getAttribute('aria-label') ?? button.textContent ?? '').trim().includes(text));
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

  it('lists the orders under their new name, and filters by status', async () => {
    const { element, press } = await create();
    expect(element.querySelector('h1')?.textContent).toContain('Órdenes');
    expect(element.textContent).toContain('1001');
    expect(element.textContent).toContain('En revisión');
    await press('Por revisar');
    expect(orders.list).toHaveBeenLastCalledWith('review', 0, 10);
  });

  it('draws ten rows while the API has not said how many there are', async () => {
    orders.list.mockReturnValueOnce(new Promise(() => {}));
    await TestBed.configureTestingModule({ imports: [Orders], providers: [{ provide: OrdersService, useValue: orders }, { provide: SessionService, useValue: session }, { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({}) } } }] }).compileComponents();
    const fixture = TestBed.createComponent(Orders);
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr')).toHaveLength(10);
  });

  it('draws the announced total, status and date of each loading row', async () => {
    orders.list.mockReturnValueOnce(new Promise(() => {}));
    await TestBed.configureTestingModule({ imports: [Orders], providers: [{ provide: OrdersService, useValue: orders }, { provide: SessionService, useValue: session }, { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({}) } } }] }).compileComponents();
    TestBed.inject(SkeletonHintsStore).set({ orders: { rows: 1, 'rows:0:number': 100, 'rows:0:name': 500, 'rows:0:total': 450, 'rows:0:status': 3, 'rows:0:createdAt': Date.parse('2026-12-25T18:00:00Z'), 'rows:0:store': 1 } });
    const fixture = TestBed.createComponent(Orders);
    fixture.detectChanges();
    const text = (fixture.nativeElement as HTMLElement).querySelector('tbody tr')!.textContent!;
    for (const shown of [`${CURRENCY_SYMBOL} 450.00`, 'Aprobado', '25/12/2026', 'Cobrada en persona']) expect(text).toContain(shown);
  });

  it('starts with ten rows and asks for as many as chosen', async () => {
    const { fixture } = await create();
    expect(orders.list).toHaveBeenLastCalledWith('', 0, 10);
    const table = fixture.debugElement.query(By.directive(SaTable)).componentInstance as SaTable;
    expect(table.pageOptions()).toEqual([10, 25, 50]);
    table.setPageSize(50);
    await fixture.whenStable();
    expect(orders.list).toHaveBeenLastCalledWith('', 0, 50);
  });

  it('asks the server for pages counted from zero', async () => {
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

  it('keeps the list of the last filter pressed, even if an earlier answer arrives later', async () => {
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

  it('goes back a page when the last order of a page leaves it', async () => {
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

  it('says inside the order that the receipt did not open, lets it be tried again and does not approve blind', async () => {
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

  it('shows the photo of every product of the order', async () => {
    const photo = 'https://cdn.ejemplo.com/product-images/tops/a.webp';
    orders.list.mockResolvedValueOnce({ items: [order({ items: [{ name: 'Blusa', size: 'S', image: photo, unitPrice: 250, quantity: 1 }] })], total: 1, inReview: 1 });
    const { press } = await create();
    await press('Ver el pedido #1001');
    expect(document.querySelector(`img[src="${photo}"]`)).not.toBeNull();
  });

  it('saves what the shipping of an order costs, which tells the customer', async () => {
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

  it('shows each garment of an order with its photo', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ items: [{ name: 'Blusa', size: 'S', image: 'https://cdn.test/blusa.webp', unitPrice: 250, quantity: 2 }] })], total: 1, inReview: 1 });
    const { press } = await create();
    await press('Ver el pedido #1001');
    expect(document.querySelector('img[src="https://cdn.test/blusa.webp"]')).not.toBeNull();
  });

  it('paints each state with its color and the phone with the flag of its country', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ status: 'approved', phone: '+1 555 010 0123' })], total: 1, inReview: 0 });
    const { press, element } = await create();
    expect(element.querySelector('[data-status="approved"]')?.textContent).toContain('Aprobad');
    await press('Ver el pedido #1001');
    const dialog = document.querySelector('[role="dialog"], dialog')!;
    expect(dialog.querySelector('[data-status="approved"]')).not.toBeNull();
    expect(dialog.querySelector('use')?.getAttribute('href')).toBe('assets/flags-sprite.svg#fi-us');
    expect(dialog.textContent).toContain('+1 555 010 0123');
  });

  it('sets out the customer, the delivery and the garments apart, with the phone as it is dialed', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ phone: '5550100123' })], total: 1, inReview: 1 });
    const { press } = await create();
    await press('Ver el pedido #1001');
    const dialog = document.querySelector('[role="dialog"], dialog')!;
    expect(Array.from(dialog.querySelectorAll('h3')).map((title) => title.textContent!.trim())).toEqual(['Cliente', 'Entrega', 'Productos', 'Envío']);
    expect(dialog.textContent).toContain('+1 555 010 0123');
    expect(dialog.querySelector('use')!.getAttribute('href')).toBe(`assets/flags-sprite.svg#fi-${DEFAULT_PHONE_COUNTRY.iso2}`);
  });

  it('opens an order with its receipt and approves it, then reads the list again', async () => {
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

  it('rejects with the reason written', async () => {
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

  it('cancels only after confirming', async () => {
    const { press } = await create();
    await press('Ver el pedido #1001');
    await press('Cancelar pedido');
    expect(orders.cancel).not.toHaveBeenCalled();
    await press('Sí, cancelar');
    expect(orders.cancel).toHaveBeenCalledWith('o1');
  });

  it('says a sale in the store was voided, not an order cancelled', async () => {
    orders.list.mockResolvedValueOnce({ items: [order({ channel: 'store', status: 'approved' })], total: 1, inReview: 0 });
    const { press } = await create();
    const said = vi.spyOn(TestBed.inject(AlertService), 'showSuccess');
    await press('Ver el pedido #1001');
    await press('Anular venta');
    await press('Sí, anular');
    expect(said).toHaveBeenCalledWith('Venta anulada', 'Pedido #1001');
  });

  it('offers no changes to whoever can only read', async () => {
    permissions.set(['orders.read']);
    const { press, find } = await create();
    await press('Ver el pedido #1001');
    expect(find('Aprobar')).toBeUndefined();
    expect(find('Cancelar pedido')).toBeUndefined();
  });

  it('shows the status of each order in a chip with its colour and icon', async () => {
    const { element } = await create();
    const chip = element.querySelector<HTMLElement>('td[data-field="status"] sa-chip')!;
    expect([chip.getAttribute('data-status'), chip.style.getPropertyValue('--sa-chip-color'), !!chip.querySelector('sa-icon')]).toEqual(['review', '#0ea5e9', true]);
  });

  it('opens straight away the order a notification points to', async () => {
    query = { order: 'o1', status: 'review' };
    await create();
    expect(orders.list).toHaveBeenCalledWith('review', 0, 10);
    expect(document.body.textContent).toContain('Barrio 1');
  });

  it('opens the order of a notice even when it is on a later page of its filter', async () => {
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

  it('sums up the orders of every status above the list', async () => {
    orders.list.mockResolvedValueOnce({ items: [order()], total: 1, inReview: 1, summary: { review: 1, pending: 2, approved: 3, rejected: 1, cancelled: 4, reviewAmount: 500, approvedAmount: 900 } } as never);
    const { element } = await create();
    expect(Array.from(element.querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '))).toEqual([`Por revisar | 1 | ${CURRENCY_SYMBOL} 500.00 en espera`, 'Sin pagar | 2 | Con unidades apartadas', `Aprobadas | 3 | ${CURRENCY_SYMBOL} 900.00 vendidos`, 'Rechazadas y canceladas | 5 | 4 canceladas']);
  });
});
