import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { By } from '@angular/platform-browser';
import { SaTable } from '@shared/components';
import { Router, provideRouter } from '@angular/router';

import { CustomersService } from '@features/customers/services/customers.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SessionService } from '@core/session/session.service';
import { Customers } from './customers';

describe('Customers', () => {
  const api = {
    subscribers: vi.fn(async (_search: string, _page: number) => ({
      total: 2,
      items: [{ email: 'nueva@example.test', at: '2026-12-24T20:45:00Z', welcomed: true, account: false }, { email: 'luz@example.test', at: '2026-12-20T10:00:00Z', welcomed: false, account: true }],
    })),
    list: vi.fn(async (_search: string, _page: number) => ({
      total: 1,
      summary: { total: 1, recent: 1, buyers: 0 },
      items: [{ id: 'u1', email: 'ana@example.test', name: 'Ana María López', phone: '+1 555 010 0123', address: 'Barrio uno', city: 'Ciudad Norte', region: 'Centro', photo: null, since: '2026-12-20T10:00:00Z', orders: 2, spent: 500, chat: 'c1', mail: false }],
    })),
  };
  let fixture: ComponentFixture<Customers>;
  let element: HTMLElement;
  let go: ReturnType<typeof vi.spyOn>;

  // jsdom no trae `scrollTo`, que las pestañas llaman para dejar a la vista la elegida.
  beforeAll(() => {
    HTMLElement.prototype.scrollTo = () => undefined;
  });
  afterAll(() => {
    delete (HTMLElement.prototype as Partial<HTMLElement>).scrollTo;
  });

  beforeEach(async () => {
    vi.clearAllMocks();
    TestBed.configureTestingModule({ imports: [Customers], providers: [provideRouter([]), { provide: CustomersService, useValue: api }, { provide: SessionService, useValue: { hasPermission: () => true } }] });
    go = vi.spyOn(TestBed.inject(Router), 'navigate').mockResolvedValue(true);
    fixture = TestBed.createComponent(Customers);
    element = fixture.nativeElement;
    await fixture.whenStable();
  });

  it('dibuja cada fila en carga como la anunció la API: sin teléfono queda un guion, y el boletín conserva cada respuesta', async () => {
    TestBed.inject(SkeletonHintsStore).set({ customers: { rows: 2, 'rows:0:name': 500, 'rows:0:email': 900, 'rows:0:orders': 0, 'rows:0:spent': 0, 'rows:1:name': 500, 'rows:1:email': 900, 'rows:1:phone': 800, 'rows:1:orders': 1, 'rows:1:spent': 350, subscribers: 1, 'subscribers:0:email': 900, 'subscribers:0:welcomed': 0, 'subscribers:0:account': 0 } });
    api.list.mockReturnValueOnce(new Promise(() => undefined));
    api.subscribers.mockReturnValueOnce(new Promise(() => undefined));
    const early = TestBed.createComponent(Customers);
    early.detectChanges();
    const cells = (field: string) => Array.from((early.nativeElement as HTMLElement).querySelectorAll(`tbody td[data-field="${field}"]`), (cell) => cell.textContent!.trim());
    expect(cells('phone')).toEqual(['—', '+1 555 000 0000']);
    expect(cells('spent')).toEqual([`${CURRENCY_SYMBOL} 0.00`, `${CURRENCY_SYMBOL} 350.00`]);
    (early.componentInstance as unknown as { show(view: string): void }).show('newsletter');
    early.detectChanges();
    expect([cells('welcomed'), cells('account')]).toEqual([['—'], ['Todavía no']]);
  });

  it('arranca con diez filas y pide tantas como se elijan, cada pestaña por su cuenta', async () => {
    expect(api.list).toHaveBeenLastCalledWith('', 0, 10);
    const table = () => fixture.debugElement.query(By.directive(SaTable)).componentInstance as SaTable;
    expect(table().pageOptions()).toEqual([10, 25, 50]);
    table().setPageSize(25);
    await fixture.whenStable();
    expect(api.list).toHaveBeenLastCalledWith('', 0, 25);
    Array.from(element.querySelectorAll<HTMLElement>('sa-tabs button')).find((tab) => tab.textContent?.includes('Boletín'))!.click();
    await fixture.whenStable();
    expect(api.subscribers).toHaveBeenLastCalledWith('', 0, 10);
  });

  it('no afirma que no hay nadie cuando la lista no se pudo leer', async () => {
    api.list.mockRejectedValueOnce(new Error('No se pudieron cargar los clientes.'));
    const failed = TestBed.createComponent(Customers);
    await failed.whenStable();
    const text = (failed.nativeElement as HTMLElement).textContent!;
    expect(text).not.toContain('Todavía no se ha registrado');
    expect(text).toContain('La lista no se pudo cargar.');
  });

  it('dice que está cargando, y no que no hay nadie, mientras la API no ha dicho cuántos', async () => {
    api.list.mockReturnValueOnce(new Promise(() => undefined));
    // La carga de antes dejó las filas aprendidas: esta es la primera vez que se entra.
    TestBed.inject(SkeletonHintsStore).clear();
    const early = TestBed.createComponent(Customers);
    early.detectChanges();
    const text = (early.nativeElement as HTMLElement).textContent!;
    expect(text).toContain('Cargando clientes…');
    expect(text).not.toContain('Todavía no se ha registrado');
  });

  it('lista los clientes registrados con sus datos y lo que compraron', () => {
    const row = element.querySelector('tbody tr')!.textContent!;
    for (const text of ['Ana María López', 'ana@example.test', '+1 555 010 0123', 'Ciudad Norte, Centro', `${CURRENCY_SYMBOL} 500.00`]) expect(row).toContain(text);
    expect(element.querySelector('tbody sa-avatar')!.textContent!.trim()).toBe('AL');
    expect(element.textContent).toContain('Registrados');
  });

  it('lista quién se suscribió al boletín en su propia pestaña, con su bienvenida y si tiene cuenta', async () => {
    expect(api.subscribers).not.toHaveBeenCalled();
    Array.from(element.querySelectorAll<HTMLElement>('sa-tabs button')).find((tab) => tab.textContent?.includes('Boletín'))!.click();
    await fixture.whenStable();
    expect(api.subscribers).toHaveBeenCalledWith('', 0, 10);
    const rows = Array.from(element.querySelectorAll('tbody tr'), (row) => row.textContent!.replace(/\s+/g, ' '));
    expect(rows[0]).toContain('nueva@example.test');
    expect(rows[0]).toContain('Enviada');
    expect(rows[0]).toContain('Todavía no');
    expect(rows[1]).toContain('Sí');
  });

  it('conserva las cifras de las cuentas cuando se abre el boletín antes de que lleguen', async () => {
    let answer!: () => void;
    const late = await api.list('', 0);
    api.list.mockImplementationOnce(() => new Promise((resolve) => (answer = () => resolve(late))));
    const early = TestBed.createComponent(Customers);
    early.detectChanges();
    const view = early.componentInstance as unknown as { show(view: string): void; data(): unknown; rows(): unknown[] };
    view.show('newsletter');
    answer();
    await early.whenStable();
    expect(view.data()).not.toBeNull();
  });

  it('no muestra las filas de antes mientras se vuelve a leer una pestaña', async () => {
    const view = fixture.componentInstance as unknown as { show(view: string): void };
    view.show('newsletter');
    await fixture.whenStable();
    api.list.mockImplementationOnce(() => new Promise(() => undefined));
    view.show('accounts');
    fixture.detectChanges();
    expect(element.textContent).not.toContain('Ana María López');
  });

  it('da a cada fila en espera del boletín su propia clave', () => {
    TestBed.inject(SkeletonRowsService).learn('customers', { subscribers: [{ email: 'a@example.test' }, { email: 'b@example.test' }] });
    const rows = (fixture.componentInstance as unknown as { pendingSubscribers(): readonly { id?: unknown }[] }).pendingSubscribers();
    expect(new Set(rows.map((row) => row.id)).size).toBe(2);
  });

  it('abre el chat de un cliente, y apaga el correo cuando no tiene', () => {
    const [chat, mail] = Array.from(element.querySelectorAll<HTMLButtonElement>('tbody button'));
    expect(chat!.getAttribute('aria-label')).toBe('Ver conversación de Ana María López');
    expect(mail!.disabled).toBe(true);
    chat!.click();
    expect(go).toHaveBeenCalledWith(['/conversations'], { queryParams: { chat: 'c1' } });
  });
});
