import { TestBed } from '@angular/core/testing';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { provideRouter } from '@angular/router';

import { OrdersService, type AdminOrder } from '@shared/orders/orders.service';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { PendingService } from '@shared/inbox/pending.service';
import { signal } from '@angular/core';
import { Notifications } from './notifications';

describe('Notifications', () => {
  let waiting: AdminOrder[];
  let ping: () => void;
  const stop = vi.fn();
  const mail = signal([{ kind: 'message', key: 'ana@example.test', title: 'Ana López', detail: 'Re: tu pedido', at: '2026-12-23T10:00:00Z' }]);
  const unseen = signal(0);
  const markSeen = vi.fn(async () => unseen.set(0));
  const orders = {
    list: vi.fn(async () => ({ items: waiting, total: waiting.length, inReview: waiting.length })),
    popularity: vi.fn(async () => ({ today: [{ productId: 'p1', name: 'Blusa', image: '', likes: 3 }], week: [] })),
    watchReceipts: vi.fn((listener: () => void) => ((ping = listener), stop)),
  };
  const order = { id: 'o1', number: 1001, name: 'Ana López', total: 500, receiptUploadedAt: '2026-12-23T10:00:00Z' } as AdminOrder;

  const pending = { items: mail, total: unseen, markSeen, history: signal([]), historyState: signal('ready') };

  const create = async () => {
    await TestBed.configureTestingModule({ imports: [Notifications], providers: [provideRouter([]), { provide: OrdersService, useValue: orders }, { provide: PendingService, useValue: pending }] }).compileComponents();
    const fixture = TestBed.createComponent(Notifications);
    await fixture.whenStable();
    return { fixture, element: fixture.nativeElement as HTMLElement };
  };

  beforeEach(() => {
    vi.clearAllMocks();
    waiting = [order];
  });

  it('lists the receipts to review, each with a way to its order', async () => {
    const { element } = await create();
    expect(element.querySelector('h1')?.textContent).toContain('Notificaciones');
    expect(element.textContent).toContain('Pedido #1001');
    expect(element.textContent).toContain('Ana López');
    expect(element.querySelector('a[href="/orders?status=review&order=o1"]')).not.toBeNull();
    expect(orders.list).toHaveBeenCalledWith('review', 0);
  });

  it('lists the orders just placed and still unpaid, each with a way to it', async () => {
    mail.update((items) => [...items, { kind: 'order', key: 'o2', status: 'pending', title: 'Pedido nuevo 1002', detail: `Beto · ${CURRENCY_SYMBOL} 250`, at: '2026-12-23T11:00:00Z' } as never]);
    const { element } = await create();
    expect(element.textContent).toContain('Pedido nuevo 1002');
    expect(element.querySelector('a[href="/orders?status=pending&order=o2"]')).not.toBeNull();
    expect(element.querySelector('a[href^="/mail?thread=o2"]')).toBeNull();
    mail.update((items) => items.slice(0, 1));
  });

  it('marks the notices as seen while it is in front', async () => {
    unseen.set(2);
    const { fixture } = await create();
    expect(markSeen).toHaveBeenCalledTimes(1);
    unseen.set(1);
    await fixture.whenStable();
    expect(markSeen).toHaveBeenCalledTimes(2);
  });

  it('does not mark as seen what arrives while the tab is hidden, and does on coming back', async () => {
    const state = vi.spyOn(document, 'visibilityState', 'get').mockReturnValue('hidden');
    unseen.set(1);
    await create();
    expect(markSeen).not.toHaveBeenCalled();
    state.mockReturnValue('visible');
    document.dispatchEvent(new Event('visibilitychange'));
    expect(markSeen).toHaveBeenCalledTimes(1);
    state.mockRestore();
  });

  it('lists the unread chats with the mail, each to its conversation', async () => {
    mail.update((items) => [...items, { kind: 'chat', key: 'c1', title: 'Chat de Beto', detail: 'Hola', at: '2026-12-23T12:00:00Z' } as never]);
    const { element } = await create();
    expect(element.textContent).toContain('Chat de Beto');
    expect(element.querySelector('a[href="/conversations?chat=c1"]')).not.toBeNull();
    mail.update((items) => items.slice(0, 1));
  });

  it('lists the unread mail too, each with a way to its conversation', async () => {
    const { element } = await create();
    const link = element.querySelector('a[href^="/mail?thread=ana"]');
    expect(link).not.toBeNull();
    expect(element.textContent).toContain('Re: tu pedido');
  });

  it('adds what arrives while it is open, and stops listening on leaving', async () => {
    const { element, fixture } = await create();
    waiting = [order, { ...order, id: 'o2', number: 1002 }];
    orders.popularity.mockClear();
    ping();
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.textContent).toContain('Pedido #1002');
    // Un comprobante no cambia lo que gusta: solo se vuelve a leer lo que espera revisión.
    expect(orders.popularity).not.toHaveBeenCalled();
    fixture.destroy();
    expect(stop).toHaveBeenCalled();
  });

  it('keeps saying that the likes failed, and reads them again, when a receipt arrives', async () => {
    orders.popularity.mockRejectedValueOnce(new Error('No se pudieron cargar los me gusta.'));
    const { element, fixture } = await create();
    expect(element.textContent).toContain('No se pudieron cargar los me gusta.');
    ping();
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.querySelector('[data-likes]')!.getAttribute('aria-label')).toBe('3 me gusta');
  });

  it('shows the most liked garments of today and of the week', async () => {
    const { element } = await create();
    expect(element.textContent).toContain('Blusa');
    expect(element.querySelector('[data-likes]')!.getAttribute('aria-label')).toBe('3 me gusta');
    expect(element.textContent).toContain('Todavía no hay me gusta esta semana');
  });

  it('says there is nothing waiting', async () => {
    waiting = [];
    const { element } = await create();
    expect(element.textContent).toContain('No hay comprobantes por revisar');
  });

  const cards = (element: HTMLElement) => Array.from(element.querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '));

  it('sums up what waits and what people like', async () => {
    const { element } = await create();
    expect(cards(element)).toEqual(['Por revisar | 1 | Comprobantes en espera', `Monto en espera | ${CURRENCY_SYMBOL} 500.00 | Por aprobar`, 'Más gustada hoy | 3 | Blusa', 'Más gustada en la semana | 0 | Sin me gusta todavía']);
  });

  it('draws the announced rows while it loads', async () => {
    orders.list.mockReturnValueOnce(new Promise(() => undefined));
    await TestBed.configureTestingModule({ imports: [Notifications], providers: [provideRouter([]), { provide: OrdersService, useValue: orders }, { provide: PendingService, useValue: { items: mail, total: unseen, markSeen, history: signal([]), historyState: signal('ready') } }] }).compileComponents();
    TestBed.inject(SkeletonHintsStore).set({ notifications: { waiting: 3 } });
    const fixture = TestBed.createComponent(Notifications);
    fixture.detectChanges();
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('[data-waiting] li[data-sk-row]')).toHaveLength(3);
  });

  it('shows each liked garment with its photo, a heart and how many, in a column that fits a phone', async () => {
    const { element } = await create();
    const row = element.querySelector('section[aria-label="Más gustadas hoy"] li')!;
    const count = row.querySelector('[data-likes]')!;
    expect([count.textContent!.trim(), count.getAttribute('aria-label'), row.textContent!.includes('me gusta')]).toEqual(['3', '3 me gusta', false]);
    expect(count.querySelector('sa-icon')).not.toBeNull();
    expect(row.querySelector('[data-photo]')!.classList).toContain('size-14');
    expect(element.querySelector('[data-popular]')!.classList).toContain('grid-cols-1');
  });

  it('draws the photo boxes of the liked garments while they load', async () => {
    orders.popularity.mockReturnValueOnce(new Promise(() => undefined));
    await TestBed.configureTestingModule({ imports: [Notifications], providers: [provideRouter([]), { provide: OrdersService, useValue: orders }, { provide: PendingService, useValue: { items: mail, total: unseen, markSeen, history: signal([]), historyState: signal('ready') } }] }).compileComponents();
    TestBed.inject(SkeletonHintsStore).set({ notifications: { today: 2 } });
    const fixture = TestBed.createComponent(Notifications);
    fixture.detectChanges();
    await fixture.whenStable();
    const boxes = (fixture.nativeElement as HTMLElement).querySelectorAll('section[aria-label="Más gustadas hoy"] li[data-sk-row] [data-photo][data-sk-box]');
    expect(boxes).toHaveLength(2);
  });

  it('draws no likes rows while loading unless the API announced them', async () => {
    orders.popularity.mockReturnValueOnce(new Promise(() => undefined));
    await TestBed.configureTestingModule({ imports: [Notifications], providers: [provideRouter([]), { provide: OrdersService, useValue: orders }, { provide: PendingService, useValue: { items: mail, total: unseen, markSeen, history: signal([]), historyState: signal('ready') } }] }).compileComponents();
    TestBed.inject(SkeletonHintsStore).set({ notifications: { today: 0 } });
    const fixture = TestBed.createComponent(Notifications);
    fixture.detectChanges();
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelectorAll('section[aria-label^="Más gustadas"] li[data-sk-row]')).toHaveLength(0);
    // Sabido que hoy no hay nada, se dice ya; de la semana todavía no se sabe y no se afirma.
    expect(element.textContent).toContain('Todavía no hay me gusta hoy.');
    expect(element.textContent).not.toContain('Todavía no hay me gusta esta semana.');
  });
});
