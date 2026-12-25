import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { Router, provideRouter } from '@angular/router';

import { CustomersService } from '@features/customers/services/customers.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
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

  it('lists the registered customers with their data and what they bought', () => {
    const row = element.querySelector('tbody tr')!.textContent!;
    for (const text of ['Ana María López', 'ana@example.test', '+1 555 010 0123', 'Ciudad Norte, Centro', `${CURRENCY_SYMBOL} 500.00`]) expect(row).toContain(text);
    expect(element.querySelector('tbody sa-avatar')!.textContent!.trim()).toBe('AL');
    expect(element.textContent).toContain('Registrados');
  });

  it('lists who subscribed to the newsletter in its own tab, with their welcome and whether they have an account', async () => {
    expect(api.subscribers).not.toHaveBeenCalled();
    Array.from(element.querySelectorAll<HTMLElement>('sa-tabs button')).find((tab) => tab.textContent?.includes('Boletín'))!.click();
    await fixture.whenStable();
    expect(api.subscribers).toHaveBeenCalledWith('', 0);
    const rows = Array.from(element.querySelectorAll('tbody tr'), (row) => row.textContent!.replace(/\s+/g, ' '));
    expect(rows[0]).toContain('nueva@example.test');
    expect(rows[0]).toContain('Enviada');
    expect(rows[0]).toContain('Todavía no');
    expect(rows[1]).toContain('Sí');
  });

  it('keeps the figures of the accounts when the newsletter is opened before they arrive', async () => {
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

  it('does not show the rows of before while a tab is read again', async () => {
    const view = fixture.componentInstance as unknown as { show(view: string): void };
    view.show('newsletter');
    await fixture.whenStable();
    api.list.mockImplementationOnce(() => new Promise(() => undefined));
    view.show('accounts');
    fixture.detectChanges();
    expect(element.textContent).not.toContain('Ana María López');
  });

  it('gives each waiting row of the newsletter its own key', () => {
    TestBed.inject(SkeletonRowsService).learn('customers', { subscribers: [{ email: 'a@example.test' }, { email: 'b@example.test' }] });
    const rows = (fixture.componentInstance as unknown as { pendingSubscribers(): readonly { id?: unknown }[] }).pendingSubscribers();
    expect(new Set(rows.map((row) => row.id)).size).toBe(2);
  });

  it('opens the chat of a customer, and leaves the mail off when there is none', () => {
    const [chat, mail] = Array.from(element.querySelectorAll<HTMLButtonElement>('tbody button'));
    expect(chat!.getAttribute('aria-label')).toBe('Ver conversación de Ana María López');
    expect(mail!.disabled).toBe(true);
    chat!.click();
    expect(go).toHaveBeenCalledWith(['/conversations'], { queryParams: { chat: 'c1' } });
  });
});
