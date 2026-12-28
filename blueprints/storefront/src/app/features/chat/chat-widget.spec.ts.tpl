import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { ChatService, type ChatHistory } from '@features/chat/services/chat.service';
import { signal } from '@angular/core';

import { AccountService, type Customer } from '@shared/account/account.service';
import { CaptchaService } from '@shared/account/captcha.service';
import { CHAT_KEY } from '@shared/chat/chat-key';
import { OrdersService } from '@shared/orders/orders.service';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { sanitizeStoreDocument } from '@shared/storefront/store-document';
import { ChatWidget } from './chat-widget';

describe('ChatWidget', () => {
  const thread = (extra: ChatHistory['messages'] = []): ChatHistory => ({ id: 'c1', name: 'Ana', status: 'open', messages: [{ id: 1, from: 'visitor', body: '¿Hay variante M?', at: '2026-12-24T10:00:00Z' }, ...extra] });
  let change: () => void;
  const chat = {
    start: vi.fn(async () => ({ ...thread(), token: 'llave' })),
    send: vi.fn(async () => thread([{ id: 2, from: 'visitor', body: '¿Y en negro?', at: '2026-12-24T10:01:00Z' }])),
    history: vi.fn(async () => thread([{ id: 2, from: 'support', body: 'Sí', at: '2026-12-24T10:02:00Z' }])),
    watch: vi.fn(async (_id: string, listener: () => void) => ((change = listener), () => undefined)),
    upload: vi.fn(async (_session: unknown, file: File) => `c1/${file.name}`),
    mine: vi.fn(async (): Promise<{ id: string } | null> => null),
    fileUrl: vi.fn(async (_session: unknown, path: string) => `https://files.test/${path}`),
    seen: vi.fn(async () => undefined),
  };
  const customer = signal<Customer | null | undefined>(null);
  const account = { customer, start: vi.fn(async () => undefined) };
  const orders = { profile: vi.fn(async () => ({ name: 'Gonzalo Castro' })) };
  const captcha = { token: vi.fn(async () => 'persona') };
  const published = { sections: [{ id: 'h', type: 'header', visible: true, settings: { brand: 'MI TIENDA' } }] };
  const design = vi.fn((): { sections: readonly unknown[] } => published);
  let fixture: ComponentFixture<ChatWidget>;
  let element: HTMLElement;

  const create = async () => {
    TestBed.configureTestingModule({ imports: [ChatWidget], providers: [{ provide: ChatService, useValue: chat }, { provide: AccountService, useValue: account }, { provide: OrdersService, useValue: orders }, { provide: CaptchaService, useValue: captcha }, { provide: StorefrontService, useValue: { design, look: () => ({ theme: sanitizeStoreDocument({}).storeDesign.theme, mode: 'light', palette: { primary: [], surface: [] } }) } }] });
    fixture = TestBed.createComponent(ChatWidget);
    element = fixture.nativeElement;
    await fixture.whenStable();
  };
  const button = (label: string) => Array.from(element.querySelectorAll('button')).find((entry) => (entry.getAttribute('aria-label') ?? entry.textContent ?? '').trim() === label)!;
  const write = (selector: string, value: string) => {
    const field = element.querySelector<HTMLInputElement>(selector)!;
    field.value = value;
    field.dispatchEvent(new Event('input'));
  };
  const submit = async () => {
    element.querySelector('form')!.dispatchEvent(new Event('submit'));
    await fixture.whenStable();
  };

  beforeEach(() => {
    localStorage.clear();
    vi.clearAllMocks();
    customer.set(null);
    design.mockReturnValue(published);
  });

  it('floats a button that opens the chat, and starts it with name, email and the question', async () => {
    await create();
    expect(element.querySelector('.chat-panel')).toBeNull();
    button('Abrir el chat').click();
    await fixture.whenStable();
    await submit();
    expect(chat.start).not.toHaveBeenCalled();
    write('#chat-name', 'Ana');
    write('#chat-email', 'ana@example.test');
    write('#chat-message', '¿Hay variante M?');
    await submit();
    expect(chat.start).toHaveBeenCalledWith('Ana', 'ana@example.test', '¿Hay variante M?', 'persona');
    expect(element.querySelector('.chat-messages')!.textContent).toContain('¿Hay variante M?');
    expect(JSON.parse(localStorage.getItem(CHAT_KEY)!)).toEqual({ id: 'c1', token: 'llave' });
  });

  it('comes back to the same conversation, answered as support, and refreshes it when it changes', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-messages')?.textContent).toContain('Soporte MI TIENDA'));
    write('#chat-message', '¿Y en negro?');
    await submit();
    expect(chat.send).toHaveBeenCalledWith({ id: 'c1', token: 'llave' }, '¿Y en negro?', []);
    chat.history.mockClear();
    change();
    expect(chat.history).toHaveBeenCalled();
  });

  it('marks as read, on coming back, the answer that arrived with the tab hidden', async () => {
    let state: DocumentVisibilityState = 'hidden';
    const visibility = vi.spyOn(document, 'visibilityState', 'get').mockImplementation(() => state);
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-messages')?.textContent).toContain('Soporte MI TIENDA'));
    await fixture.whenStable();
    expect(chat.seen).not.toHaveBeenCalled();
    state = 'visible';
    document.dispatchEvent(new Event('visibilitychange'));
    await fixture.whenStable();
    expect(chat.seen).toHaveBeenCalledWith({ id: 'c1', token: 'llave' });
    visibility.mockRestore();
  });

  it('rings when support answers and the chat is not being looked at', async () => {
    const play = vi.spyOn(HTMLMediaElement.prototype, 'play').mockResolvedValue(undefined);
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-messages')?.textContent).toContain('Soporte MI TIENDA'));
    expect(play).not.toHaveBeenCalled();
    button('Ocultar el chat').click();
    chat.history.mockResolvedValueOnce(thread([{ id: 2, from: 'support', body: 'Sí', at: '2026-12-24T10:02:00Z' }, { id: 3, from: 'support', body: 'Te la aparto', at: '2026-12-24T10:03:00Z' }]));
    change();
    await vi.waitFor(() => expect(play).toHaveBeenCalledTimes(1));
    play.mockRestore();
  });

  it('shows no button when the chat section is off', async () => {
    design.mockReturnValue({ sections: [{ id: 'chat', type: 'chat', visible: false, settings: {} }] });
    await create();
    expect(element.querySelector('button')).toBeNull();
  });

  it('does not ask who is writing to someone signed in', async () => {
    customer.set({ id: 'u1', email: 'gonzalo@example.test', name: '' });
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-identity')?.textContent).toContain('Gonzalo Castro'));
    expect(element.querySelector('#chat-name')).toBeNull();
    expect(element.querySelector('#chat-email')).toBeNull();
    write('#chat-message', 'Hola');
    await submit();
    expect(chat.start).toHaveBeenCalledWith('Gonzalo Castro', 'gonzalo@example.test', 'Hola', undefined);
    expect(captcha.token).not.toHaveBeenCalled();
    customer.set(null);
    await fixture.whenStable();
    expect(element.querySelector('#chat-email')).not.toBeNull();
    expect(localStorage.getItem(CHAT_KEY)).toBeNull();
  });

  it('shows the format of an answer without running anything in it, and sends files', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    chat.history.mockResolvedValueOnce(thread([{ id: 2, from: 'support', body: '<p>Sí, en <strong>negro</strong></p><img src="x" onerror="window.hecho=1">', at: '2026-12-24T10:02:00Z', files: [{ path: 'c1/guia.pdf', name: 'guia.pdf', type: 'application/pdf', size: 10 }] }]));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-rich strong')?.textContent).toBe('negro'));
    expect(element.querySelector('.chat-rich [onerror]')).toBeNull();
    await vi.waitFor(() => expect(element.querySelector('.chat-file')?.getAttribute('href')).toBe('https://files.test/c1/guia.pdf'));
    // Un clip con su nombre; adentro, foto o PDF.
    expect(element.querySelector('.chat-attach button')!.getAttribute('aria-label')).toBe('Adjuntar archivos');
    expect(Array.from(element.querySelectorAll('.chat-attach .sa-popover-option'), (option) => option.textContent!.trim())).toEqual(['Añadir foto', 'Adjuntar PDF']);
    const input = element.querySelector<HTMLInputElement>('.chat-form input[type="file"]')!;
    const file = new File(['x'], 'variante.png', { type: 'image/png' });
    Object.defineProperty(input, 'files', { value: [file], configurable: true });
    input.dispatchEvent(new Event('change'));
    await fixture.whenStable();
    await submit();
    expect(chat.upload).toHaveBeenCalledWith({ id: 'c1', token: 'llave' }, file);
    expect(chat.send).toHaveBeenCalledWith({ id: 'c1', token: 'llave' }, '', ['c1/variante.png']);
  });

  it('follows the conversation of the account, shows it ended today and starts a clean one on demand', async () => {
    customer.set({ id: 'u1', email: 'gonzalo@example.test', name: 'Gonzalo' });
    chat.mine.mockResolvedValueOnce({ id: 'c1' });
    chat.history.mockResolvedValueOnce({ ...thread([{ id: 2, from: 'event', body: 'resolved', at: new Date().toISOString() }]), status: 'resolved' });
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-event')?.textContent).toContain('finalizada'));
    expect(chat.history).toHaveBeenCalledWith({ id: 'c1', token: '' });
    expect(element.querySelector('#chat-message')).toBeNull();
    expect(element.querySelector('.chat-attach')).toBeNull();
    button('Nuevo chat').click();
    await submit();
    expect(element.querySelector('.chat-messages')).toBeNull();
    write('#chat-message', 'Otra duda');
    await submit();
    expect(chat.send).toHaveBeenCalledWith({ id: 'c1', token: '' }, 'Otra duda', []);
    expect(element.querySelector('.chat-messages')!.textContent).toContain('¿Y en negro?');
  });

  it('opens clean when the conversation ended another day', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    chat.history.mockResolvedValueOnce({ ...thread([{ id: 2, from: 'event', body: 'resolved', at: '2026-01-02T10:02:00Z' }]), status: 'resolved' });
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-form.is-fresh #chat-message')).not.toBeNull());
    expect(element.querySelector('.chat-messages')).toBeNull();
  });

  it('reads the session before opening the conversation of an account', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: '' }));
    customer.set(undefined);
    let finish!: () => void;
    account.start.mockImplementationOnce(() => new Promise<undefined>((resolve) => (finish = () => resolve(undefined))));
    await create();
    button('Abrir el chat').click();
    await fixture.whenStable();
    expect(chat.history).not.toHaveBeenCalled();
    customer.set({ id: 'u1', email: 'gonzalo@example.test', name: 'Gonzalo' });
    finish();
    await vi.waitFor(() => expect(chat.history).toHaveBeenCalledWith({ id: 'c1', token: '' }));
    expect(localStorage.getItem(CHAT_KEY)).not.toBeNull();
  });

  it('drops a live channel that arrives after the conversation was forgotten', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    customer.set({ id: 'u1', email: 'gonzalo@example.test', name: 'Gonzalo' });
    const leave = vi.fn();
    let joined!: () => void;
    chat.watch.mockImplementationOnce(() => new Promise((resolve) => (joined = () => resolve(leave))));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(chat.watch).toHaveBeenCalled());
    customer.set(null);
    await fixture.whenStable();
    joined();
    await vi.waitFor(() => expect(leave).toHaveBeenCalled());
  });

  it('separates the days and shows what an answer quotes', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    chat.history.mockResolvedValueOnce(thread([{ id: 2, from: 'support', body: '<p>Sobre eso</p>', at: '2027-01-05T10:02:00Z', replyTo: { id: 1, from: 'visitor', preview: '¿Hay variante M?' } }]));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelectorAll('.chat-day')).toHaveLength(2));
    expect(element.querySelector('.chat-quote')!.textContent).toContain('¿Hay variante M?');
    expect(element.querySelector('.chat-quote')!.textContent).toContain('Tú');
  });

  it('starts a new conversation when the current one is full', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    chat.send.mockRejectedValueOnce(Object.assign(new Error('Esta conversación está llena. Empieza una nueva.'), { code: 'THREAD_FULL' }));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('.chat-messages')).not.toBeNull());
    write('#chat-message', 'otra');
    await submit();
    expect(element.querySelector('#chat-name')).not.toBeNull();
    expect(element.querySelector('[role="alert"]')!.textContent).toContain('llena');
    expect(localStorage.getItem(CHAT_KEY)).toBeNull();
  });

  it('forgets a conversation that no longer opens', async () => {
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'vieja' }));
    chat.history.mockRejectedValueOnce(Object.assign(new Error('no'), { code: 'NOT_FOUND' }));
    await create();
    button('Abrir el chat').click();
    await vi.waitFor(() => expect(element.querySelector('#chat-name')).not.toBeNull());
    expect(localStorage.getItem(CHAT_KEY)).toBeNull();
  });
});

describe('ChatWidget, lo leído', () => {
  it('avisa que se leyó solo con el chat abierto y cuando llega algo nuevo de la tienda', async () => {
    const seen = vi.fn(async () => undefined);
    localStorage.setItem(CHAT_KEY, JSON.stringify({ id: 'c1', token: 'llave' }));
    TestBed.configureTestingModule({
      imports: [ChatWidget],
      providers: [
        { provide: ChatService, useValue: { history: vi.fn(async () => ({ id: 'c1', name: 'Ana', status: 'open', messages: [{ id: 1, from: 'support', body: 'Hola', at: new Date().toISOString() }] })), watch: vi.fn(async () => () => undefined), seen, fileUrl: vi.fn() } },
        { provide: AccountService, useValue: { customer: signal(null), start: vi.fn(async () => undefined) } },
        { provide: OrdersService, useValue: {} },
        { provide: CaptchaService, useValue: {} },
        { provide: StorefrontService, useValue: { design: () => ({ sections: [{ id: 'h', type: 'header', visible: true, settings: { brand: 'MI TIENDA' } }] }), look: () => ({ theme: sanitizeStoreDocument({}).storeDesign.theme, mode: 'light', palette: { primary: [], surface: [] } }) } },
      ],
    });
    const fixture = TestBed.createComponent(ChatWidget);
    const element: HTMLElement = fixture.nativeElement;
    await fixture.whenStable();
    expect(seen).not.toHaveBeenCalled();
    element.querySelector<HTMLButtonElement>('.chat-fab')!.click();
    await vi.waitFor(() => expect(seen).toHaveBeenCalledWith({ id: 'c1', token: 'llave' }));
    expect(seen).toHaveBeenCalledTimes(1);
  });
});
