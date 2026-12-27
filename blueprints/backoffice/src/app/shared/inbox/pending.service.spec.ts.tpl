import { TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';

import { AlertService } from '@shared/services';
import { SessionsDialogService } from '@shared/sessions/sessions-dialog.service';
import { NotificationSound } from './notification-sound';
import { PendingService, type Pending } from './pending.service';
import { PendingSource } from './pending.source';

const order = { kind: 'order' as const, key: 'o1', title: 'Comprobante del pedido #1001', detail: 'Carla · $500', at: '2026-12-23T10:00:00Z' };
const message = { kind: 'message' as const, key: 'ana@example.test', title: 'Ana', detail: 'Re: tu pedido', at: '2026-12-23T11:00:00Z' };

describe('PendingService', () => {
  let answer: Pending;
  /** El origen no contesta. */
  let failing = false;
  let ping: () => void;
  let listening = false;
  const markSeen = vi.fn(async () => undefined);
  const sound = { play: vi.fn() };
  const router = { url: '/metrics', navigate: vi.fn(async () => true) };
  const toasts = vi.fn();

  const create = () => {
    ping = () => undefined;
    router.url = '/metrics';
    TestBed.configureTestingModule({
      providers: [
        { provide: PendingSource, useValue: { fetch: async () => (failing ? Promise.reject(new Error('offline')) : answer), markSeen, watch: (listener: () => void) => ((ping = listener), (listening = true), () => ((ping = () => undefined), (listening = false))) } },
        { provide: NotificationSound, useValue: sound },
        { provide: AlertService, useValue: { showInfo: toasts } },
        { provide: Router, useValue: router },
      ],
    });
    return TestBed.inject(PendingService);
  };
  const settle = () => new Promise((resolve) => setTimeout(resolve));

  beforeEach(() => {
    vi.clearAllMocks();
    failing = false;
  });
  afterEach(() => vi.unstubAllGlobals());

  it('keeps the week of notices for the bell and rings when a garment gets a new like', async () => {
    const like = { kind: 'like' as const, key: 'p1:2026-12-24', title: 'Blusa', detail: 'Me gusta de hoy', likes: 1, image: '', at: '2026-12-24T10:00:00Z' };
    answer = { orders: 0, messages: 0, items: [], history: [like] };
    const pending = create();
    pending.start();
    await settle();
    expect(pending.history()).toEqual([like]);
    expect(sound.play).not.toHaveBeenCalled();
    answer = { orders: 0, messages: 0, items: [], history: [{ ...like, likes: 2, at: '2026-12-24T11:00:00Z' }] };
    ping();
    await settle();
    expect(sound.play).toHaveBeenCalledOnce();
    expect(toasts.mock.calls[0]!.slice(0, 2)).toEqual(['Blusa', '2 me gusta']);
    pending.open(like);
    expect(router.navigate).toHaveBeenCalledWith(['/notifications']);
  });

  it('lists what is still waiting even when the week does not carry it', async () => {
    const recent = { ...message, at: '2026-12-24T09:00:00Z' };
    answer = { orders: 1, messages: 1, items: [order, recent], history: [recent] };
    const pending = create();
    pending.start();
    await settle();
    expect(pending.history()).toEqual([recent, order]);
  });

  it('opens the sessions of the account from the notice of a new sign-in', async () => {
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.open({ kind: 'session', key: 's1', title: 'Se entró a tu cuenta', detail: 'Chrome · Android · teléfono', at: '2026-12-26T10:00:00Z' });
    expect(TestBed.inject(SessionsDialogService).visible()).toBe(true);
    expect(router.navigate).not.toHaveBeenCalled();
  });

  it('says whether the week has arrived, and that it failed only when it never did', async () => {
    answer = { orders: 0, messages: 0, items: [], history: [message] };
    const pending = create();
    expect(pending.historyState()).toBe('loading');
    failing = true;
    const stop = pending.start();
    await settle();
    expect(pending.historyState()).toBe('failed');
    failing = false;
    const retry = pending.refresh();
    // Mientras reintenta se ve que está cargando: el botón no queda mudo.
    expect(pending.historyState()).toBe('loading');
    await retry;
    expect(pending.historyState()).toBe('ready');
    failing = true;
    await pending.refresh();
    expect([pending.historyState(), pending.history().length]).toEqual(['ready', 1]);
    stop();
    expect(pending.historyState()).toBe('loading');
  });

  it('does not ring again when a heart is taken off and put back', async () => {
    const like = { kind: 'like' as const, key: 'p1:2026-12-24', title: 'Blusa', detail: 'Me gusta de hoy', likes: 2, at: '2026-12-24T10:00:00Z' };
    answer = { orders: 0, messages: 0, items: [], history: [like] };
    const pending = create();
    pending.start();
    await settle();
    answer = { orders: 0, messages: 0, items: [], history: [{ ...like, at: '2026-12-24T11:00:00Z' }] };
    ping();
    await settle();
    expect(sound.play).not.toHaveBeenCalled();
  });

  it('counts what was already waiting without ringing', async () => {
    answer = { orders: 1, messages: 2, items: [order] };
    const pending = create();
    const stop = pending.start();
    await settle();
    expect([pending.badge('orders'), pending.badge('mail'), pending.badge('notifications'), pending.badge('users')]).toEqual([1, 2, 3, 0]);
    expect(pending.items()).toEqual([order]);
    expect(sound.play).not.toHaveBeenCalled();
    expect(toasts).not.toHaveBeenCalled();
    stop();
    expect(listening).toBe(false);
    expect(pending.badge('mail')).toBe(0);
  });

  it('warns through the system too when the tab is not in front', async () => {
    const focus = vi.spyOn(document, 'hasFocus').mockReturnValue(false);
    const shown = vi.fn();
    vi.stubGlobal('Notification', class {
      static readonly permission = 'granted';
      constructor(title: string, options: NotificationOptions) {
        shown(title, options.body);
      }
    });
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.start();
    await settle();
    answer = { orders: 1, messages: 0, items: [order] };
    ping();
    await settle();
    expect(shown).toHaveBeenCalledWith(order.title, order.detail);
    focus.mockRestore();
  });

  it('rings for the open conversation when the panel has no focus', async () => {
    const focus = vi.spyOn(document, 'hasFocus').mockReturnValue(false);
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.start();
    await settle();
    pending.reading.set(message.key);
    answer = { orders: 0, messages: 1, items: [message] };
    ping();
    await settle();
    expect(sound.play).toHaveBeenCalledTimes(1);
    focus.mockRestore();
  });

  it('asks for the notification permission again if the first gesture did not count', async () => {
    const request = vi.fn(async () => 'granted');
    vi.stubGlobal('Notification', class {
      static readonly permission = 'default';
      static readonly requestPermission = request;
    });
    const activation = { isActive: false };
    Object.defineProperty(navigator, 'userActivation', { value: activation, configurable: true });
    answer = { orders: 0, messages: 0, items: [] };
    create().start();
    document.dispatchEvent(new Event('click'));
    expect(request).not.toHaveBeenCalled();
    activation.isActive = true;
    document.dispatchEvent(new Event('click'));
    // Las pruebas anteriores dejan otros servicios escuchando: lo que importa es que, una vez pedido, no se repite.
    expect(request).toHaveBeenCalled();
    const asked = request.mock.calls.length;
    document.dispatchEvent(new Event('click'));
    expect(request).toHaveBeenCalledTimes(asked);
    Reflect.deleteProperty(navigator, 'userActivation');
  });

  it('rings and shows a notice that leads there when something new arrives', async () => {
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.start();
    await settle();
    answer = { orders: 1, messages: 0, items: [order] };
    ping();
    await settle();
    expect(sound.play).toHaveBeenCalledTimes(1);
    const [title, detail, action] = toasts.mock.calls[0] as [string, string, { execute: () => void }];
    expect([title, detail]).toEqual([order.title, order.detail]);
    // Arriba y centrado, como los demás avisos: sin posición propia.
    expect(toasts.mock.calls[0]).toHaveLength(4);
    action.execute();
    expect(router.navigate).toHaveBeenCalledWith(['/orders'], { queryParams: { status: 'review', order: 'o1' } });
    ping();
    await settle();
    expect(sound.play).toHaveBeenCalledTimes(1);
  });

  it('does not ring for something older that shows up when another thing is solved', async () => {
    answer = { orders: 9, messages: 0, items: [order] };
    const pending = create();
    pending.start();
    await settle();
    answer = { orders: 8, messages: 0, items: [{ ...order, key: 'viejo', at: '2026-12-20T10:00:00Z' }] };
    ping();
    await settle();
    expect(sound.play).not.toHaveBeenCalled();
  });

  it('does not announce a message of the conversation being read', async () => {
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.start();
    await settle();
    // La pantalla dice qué conversación está abierta: elegirla en la lista no cambia la dirección.
    pending.reading.set('ana@example.test');
    answer = { orders: 0, messages: 1, items: [message] };
    ping();
    await settle();
    expect(toasts).not.toHaveBeenCalled();
    pending.open(message);
    expect(router.navigate).toHaveBeenCalledWith(['/mail'], { queryParams: { thread: 'ana@example.test' } });
  });

  it('counts on the bell only what has not been seen, and the orders stay pending', async () => {
    answer = { orders: 2, messages: 0, unseen: 1, items: [order] };
    const pending = create();
    pending.start();
    await settle();
    expect([pending.total(), pending.badge('notifications'), pending.badge('orders')]).toEqual([1, 1, 2]);
    await pending.markSeen();
    expect([pending.total(), pending.badge('notifications'), pending.badge('orders')]).toEqual([0, 0, 2]);
    expect(markSeen).toHaveBeenCalled();
  });

  it('counts the chats apart and takes their notice to the conversation', async () => {
    answer = { orders: 0, messages: 0, chats: 2, unseen: 2, items: [] };
    const pending = create();
    pending.start();
    await settle();
    expect(pending.badge('conversations')).toBe(2);
    pending.open({ kind: 'chat', key: 'c1', title: 'Chat de Ana', detail: 'Hola', at: '2026-12-24T10:00:00Z' });
    expect(router.navigate).toHaveBeenLastCalledWith(['/conversations'], { queryParams: { chat: 'c1' } });
  });

  it('takes a mention to the conversation where you were named, even if it is open', () => {
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.reading.set('c1');
    pending.open({ kind: 'mention', key: 'c1', title: 'Julia te mencionó', detail: '@Gabriel mira', at: '2026-12-24T10:00:00Z' });
    expect(router.navigate).toHaveBeenLastCalledWith(['/conversations'], { queryParams: { chat: 'c1' } });
  });

  it('takes a new order to the unpaid ones, and a receipt to those to review', () => {
    answer = { orders: 0, messages: 0, items: [] };
    const pending = create();
    pending.open({ ...order, title: 'Pedido nuevo 1002', status: 'pending' });
    expect(router.navigate).toHaveBeenLastCalledWith(['/orders'], { queryParams: { status: 'pending', order: 'o1' } });
    pending.open(order);
    expect(router.navigate).toHaveBeenLastCalledWith(['/orders'], { queryParams: { status: 'review', order: 'o1' } });
  });
});
