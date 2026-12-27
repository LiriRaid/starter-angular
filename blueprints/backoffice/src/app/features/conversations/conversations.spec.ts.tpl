import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { ActivatedRoute, Router, convertToParamMap, provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { ChatsService, type ChatSummary, type ChatThread } from '@shared/inbox/chats.service';
import { PendingService } from '@shared/inbox/pending.service';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SessionService } from '@core/session/session.service';
import { SaComposer } from '@shared/inbox/sa-composer/sa-composer';
import { SaPopover, SaSelect } from '@shared/components';
import { Conversations } from './conversations';

describe('Conversations', () => {
  const summary: ChatSummary = { id: 'c1', name: 'Ana López', email: 'ana@example.test', lastAt: '2026-12-24T10:00:00Z', preview: '¿Hay variante M?', from: 'visitor', verified: false, status: 'open', photo: null, unread: 1 };
  const other: ChatSummary = { ...summary, id: 'c2', name: 'Luz Paz', email: 'luz@example.test', preview: 'Gracias', from: 'support', unread: 0 };
  const chat: ChatThread = {
    id: 'c1', name: 'Ana López', email: 'ana@example.test', verified: false, status: 'open', photo: 'https://files.test/ana', createdAt: '2026-12-24T10:00:00Z',
    messages: [{ id: 1, from: 'visitor', body: '¿Hay <b>variante</b> M?', at: '2026-12-24T10:00:00Z', files: [{ path: 'c1/a.png', name: 'variante.png', type: 'image/png', size: 2048 }] }],
    orders: [{ id: 'o1', number: 1, status: 'approved', total: 250 }],
    profile: { name: 'Ana López', phone: '+1 555 010 0123', address: 'Barrio uno', city: 'Ciudad Norte', region: 'Centro' },
  };
  const chats = {
    list: vi.fn(async () => [summary, other]),
    thread: vi.fn(async (id: string) => ({ ...chat, id })),
    reply: vi.fn(async (id: string, body: string, kind: 'support' | 'note', _files?: readonly string[], _replyTo?: number, _mentions?: readonly string[]) => ({ ...chat, id, messages: [...chat.messages, { id: 2, from: kind, body, at: '2026-12-24T10:01:00Z' }] })),
    upload: vi.fn(async (_id: string, file: File) => ({ path: 'c1/b.pdf', name: file.name, type: file.type, size: file.size })),
    fileUrl: vi.fn(async (path: string) => `https://files.test/${path}`),
    setStatus: vi.fn(async (id: string, status: 'open' | 'pending' | 'resolved') => ({ ...chat, id, status, messages: [...chat.messages, { id: 2, from: 'event' as const, body: status === 'open' ? 'reopened' : status, at: chat.createdAt }] })),
    team: vi.fn(async () => [{ id: 'u2', name: 'Julia Ramos', role: 'Administrador', presence: 'online' as const, avatarUrl: null }]),
    replies: vi.fn(async () => [{ id: 'r1', title: 'Envíos', body: '<p>A todo el país</p>' }]),
    saveReply: vi.fn(async () => []),
    deleteReply: vi.fn(async () => []),
    watch: vi.fn(() => () => undefined),
  };
  const pending = { refresh: vi.fn(async () => undefined), reading: { set: vi.fn() } };
  // jsdom no mide texto; el editor lo pregunta para llevar el cursor a la vista.
  const rects = () => [{ top: 0, bottom: 0, left: 0, right: 0, width: 0, height: 0 }] as unknown as DOMRectList;
  Object.assign(Range.prototype, { getClientRects: rects, getBoundingClientRect: () => rects()[0] });
  Object.assign(Text.prototype, { getClientRects: rects });
  // jsdom no abre popovers: la lista de menciones se comprueba por lo que dibuja.
  Object.assign(HTMLElement.prototype, { showPopover: () => undefined, hidePopover: () => undefined, togglePopover: () => undefined });
  let fixture: ComponentFixture<Conversations>;
  let element: HTMLElement;

  let go: ReturnType<typeof vi.spyOn>;
  const create = async (query: Record<string, string> = {}, before?: () => void, params: Record<string, string> = {}) => {
    TestBed.configureTestingModule({
      imports: [Conversations],
      providers: [
        provideRouter([]),
        { provide: ChatsService, useValue: chats },
        { provide: PendingService, useValue: pending },
        { provide: SessionService, useValue: { hasPermission: () => true } },
        { provide: ActivatedRoute, useValue: { queryParamMap: of(convertToParamMap(query)), paramMap: of(convertToParamMap(params)) } },
      ],
    });
    before?.();
    go = vi.spyOn(TestBed.inject(Router), 'navigate').mockResolvedValue(true);
    fixture = TestBed.createComponent(Conversations);
    element = fixture.nativeElement;
    await fixture.whenStable();
  };

  beforeEach(() => vi.clearAllMocks());

  const cards = () => Array.from(element.querySelectorAll<HTMLButtonElement>('.conversation-card'));
  const click = async (target: HTMLElement) => {
    target.click();
    await fixture.whenStable();
  };
  const button = (text: string) => Array.from(element.querySelectorAll('button')).find((entry) => (entry.getAttribute('aria-label') ?? entry.textContent ?? '').trim() === text)!;
  const composer = () => fixture.debugElement.query(By.directive(SaComposer)).componentInstance as SaComposer;
  const statusSelect = () => fixture.debugElement.query(By.directive(SaSelect)).componentInstance as SaSelect;
  const choose = async (status: string) => {
    statusSelect().valueChange.emit(status);
    await fixture.whenStable();
  };
  const type = async (html: string) => {
    composer().editor!.commands.setContent(html, { emitUpdate: true });
    await fixture.whenStable();
  };

  it('lists the web chats as cards, with the channel, the state and no email filter', async () => {
    await create();
    expect(cards()).toHaveLength(2);
    expect(cards()[0]!.textContent).toContain('ChatWeb-1');
    expect(cards()[0]!.textContent).toContain('Abierto');
    expect(cards()[1]!.textContent).toContain('Soporte:');
    expect(element.querySelector('.list-channels')!.querySelectorAll('button')).toHaveLength(2);
    expect(element.textContent).not.toContain('Correo');
  });

  it('opens the search from the magnifier', async () => {
    await create();
    const box = element.querySelector('.list-search')!;
    expect(box.classList).toContain('is-collapsed');
    expect(box.hasAttribute('inert')).toBe(true);
    await click(button('Buscar conversación'));
    expect(box.classList).not.toContain('is-collapsed');
    expect(box.hasAttribute('inert')).toBe(false);
  });

  it('opens a chat: channel on top, the visitor text as written, the file, and the client beside it', async () => {
    await create();
    await click(cards()[0]!);
    expect(pending.reading.set).toHaveBeenLastCalledWith('c1');
    expect(element.querySelector('.thread-head')!.textContent).toContain('Chat web • ChatWeb-1');
    expect(element.querySelector('.bubble-body')!.textContent).toBe('¿Hay <b>variante</b> M?');
    expect(element.querySelector('.bubble-image')!.getAttribute('src')).toBe('https://files.test/c1/a.png');
    await click(button('Ver variante.png'));
    expect(document.querySelector('.sa-media-preview-image')?.getAttribute('src')).toBe('https://files.test/c1/a.png');
    const client = element.querySelector('.client')!.textContent!;
    for (const text of ['ana@example.test', 'Sin verificar', '+1 555 010 0123', 'Ciudad Norte, Centro', 'Barrio uno', 'Pedido #1', 'Todavía no', 'Esperando tu respuesta']) expect(client).toContain(text);
    expect(element.querySelector('.thread-day')!.textContent!.trim()).toMatch(/Hoy|Ayer|de diciembre/);
    expect(go).toHaveBeenLastCalledWith(['/conversations', 'ana-lopez'], { replaceUrl: true });
  });

  it('replies with format as support, and keeps internal notes apart', async () => {
    await create({ chat: 'c1' });
    await type('<p>Sí, en <strong>negro</strong></p>');
    await click(button('Enviar'));
    expect(chats.reply).toHaveBeenCalledWith('c1', '<p>Sí, en <strong>negro</strong></p>', 'support', [], undefined, []);
    expect(element.querySelector('.bubble-rich strong')!.textContent).toBe('negro');
    expect(composer().editor!.getText()).toBe('');
    await click(button('Nota interna'));
    await type('<p>Ojo con esta</p>');
    await click(button('Guardar nota'));
    expect(chats.reply).toHaveBeenLastCalledWith('c1', '<p>Ojo con esta</p>', 'note', [], undefined, []);
    expect(element.querySelector('.bubble.is-note')!.textContent).toContain('solo la ve el equipo');
    // De vuelta en «Responder», el texto de ayuda también.
    await fixture.whenStable();
    expect(element.querySelector('sa-composer [data-placeholder]')!.getAttribute('data-placeholder')).toBe('Responder por Chat web…');
  });

  it('goes back to the saved state when changing it fails', async () => {
    chats.setStatus.mockRejectedValueOnce(new Error('La conversación está llena'));
    await create({ chat: 'c1' });
    // Lo que hace el selector al elegir: se queda con el valor y avisa.
    statusSelect().writeValue('resolved');
    await choose('resolved');
    expect(element.querySelector('sa-select.thread-status .sa-select-field')!.textContent).toContain('Abierto');
  });

  it('offers the client data and a search from the header menu', async () => {
    await create({ chat: 'c1' });
    const menu = () => fixture.debugElement.queryAll(By.directive(SaPopover)).find((entry) => entry.nativeElement.classList.contains('thread-menu'))!.componentInstance as SaPopover;
    menu().actionSelected.emit('info');
    await fixture.whenStable();
    expect(element.querySelector('.conversations')!.classList).toContain('show-client');
    menu().actionSelected.emit('find');
    await fixture.whenStable();
    const input = element.querySelector<HTMLInputElement>('.thread-head input')!;
    input.value = 'variante';
    input.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    expect(element.querySelector('.bubble-row.is-found')).not.toBeNull();
    button('Cerrar búsqueda').click();
    await fixture.whenStable();
    expect(element.querySelector('.bubble-row.is-found')).toBeNull();
    expect(element.querySelector('.thread-head h2')!.textContent).toContain('Ana López');
  });

  it('finds what is on screen: signs, half bold words and what the visitor wrote between angle brackets', async () => {
    chats.thread.mockResolvedValueOnce({ ...chat, messages: [{ id: 1, from: 'visitor', body: 'Ana <ana@x.test>', at: chat.createdAt }, { id: 2, from: 'support', body: '<p>Blusa &amp; short: <strong>Ho</strong>la</p>', at: chat.createdAt }] } as ChatThread);
    await create({ chat: 'c1' });
    fixture.debugElement.queryAll(By.directive(SaPopover)).find((entry) => entry.nativeElement.classList.contains('thread-menu'))!.componentInstance.actionSelected.emit('find');
    await fixture.whenStable();
    const found = async (text: string) => {
      const input = element.querySelector<HTMLInputElement>('.thread-head input')!;
      input.value = text;
      input.dispatchEvent(new Event('input'));
      await fixture.whenStable();
      return element.querySelector('.bubble-row.is-found')?.getAttribute('data-message');
    };
    expect(await found('blusa & short')).toBe('2');
    expect(await found('hola')).toBe('2');
    expect(await found('ana@x.test')).toBe('1');
  });

  it('moves a conversation between open, waiting and resolved, keeping each change in the history', async () => {
    await create({ chat: 'c1' });
    await choose('open');
    expect(chats.setStatus).not.toHaveBeenCalled();
    await choose('pending');
    expect(chats.setStatus).toHaveBeenCalledWith('c1', 'pending');
    // Ponerla en espera no anota nada en el hilo.
    expect(element.querySelector('.thread-event')).toBeNull();
    expect(element.querySelector('.client')!.textContent).toContain('En espera');
    await choose('resolved');
    expect(element.querySelector('.thread-event')!.textContent).toContain('Conversación resuelta');
    expect(element.querySelector('.contact-status')!.textContent).toContain('Resuelto');
  });

  it('marks in blue what the visitor already read, and swipes the whole row to answer', async () => {
    chats.thread.mockImplementationOnce(async (id: string) => ({ ...chat, id, visitorReadAt: '2026-12-24T10:05:00Z', messages: [
      { id: 1, from: 'support', body: '<p>Leído</p>', at: '2026-12-24T10:01:00Z' },
      { id: 2, from: 'support', body: '<p>Sin leer</p>', at: '2026-12-24T10:09:00Z' },
    ] }));
    await create({ chat: 'c1' });
    const checks = Array.from(element.querySelectorAll('.bubble-check'));
    expect(checks.map((check) => check.classList.contains('is-read'))).toEqual([true, false]);
    const row = element.querySelector<HTMLElement>('.bubble-row.is-ours')!;
    const drag = (type: string, x: number) => row.dispatchEvent(Object.assign(new MouseEvent(type, { bubbles: true, clientX: x, button: 0 }), {}));
    drag('pointerdown', 300);
    drag('pointermove', 200);
    expect(row.style.transform).toBe('translateX(-80px)');
    drag('pointerup', 200);
    await fixture.whenStable();
    expect(element.querySelector('.composer-quote')!.textContent).toContain('Respondiendo a');
  });

  it('shows the profile photo of whoever has one', async () => {
    await create({ chat: 'c1' });
    expect(element.querySelector('.thread-head img')!.getAttribute('src')).toBe('https://files.test/ana');
    expect(element.querySelector('.client img')!.getAttribute('src')).toBe('https://files.test/ana');
  });

  it('counts zero and keeps the icon when the list cannot be read', async () => {
    chats.list.mockRejectedValueOnce(new Error('No se pudo completar.'));
    await create();
    expect(element.querySelector('.list-count')!.textContent!.trim()).toBe('0');
    expect(element.querySelector('.list-empty sa-icon')).not.toBeNull();
  });

  it('draws each loading row as announced: its state, who answered last, the time and the unread', async () => {
    chats.list.mockReturnValueOnce(new Promise(() => undefined));
    const at = Date.parse('2026-12-24T15:23:00');
    await create({}, () => TestBed.inject(SkeletonHintsStore).set({ conversations: { rows: 1, 'rows:0:name': 500, 'rows:0:preview': 900, 'rows:0:at': at, 'rows:0:status': 1, 'rows:0:support': 1, 'rows:0:unread': 3 } }));
    const row = element.querySelector('.conversation-card')!;
    const status = row.querySelector('.conversation-status')!;
    expect([status.textContent!.trim(), !!status.closest('[data-sk-dynamic]')]).toEqual(['En espera', true]);
    expect(row.querySelector('.conversation-prefix')!.textContent).toBe('Soporte:');
    expect(row.querySelector('time')!.textContent!.trim()).toBe('24/12');
    expect(row.querySelector('.conversation-unread')!.textContent!.trim()).toBe('3');
  });

  it('draws no rows while it loads unless the API announced some', async () => {
    chats.list.mockReturnValueOnce(new Promise(() => undefined));
    await create();
    expect(cards()).toHaveLength(0);
    expect(element.querySelector('.list-empty')).toBeNull();
  });

  it('quotes a message when answering it', async () => {
    await create({ chat: 'c1' });
    await click(button('Responder a este mensaje'));
    expect(element.querySelector('.composer-quote')!.textContent).toContain('Respondiendo a Ana López');
    await type('<p>Sobre eso</p>');
    await click(button('Enviar'));
    expect(chats.reply).toHaveBeenLastCalledWith('c1', '<p>Sobre eso</p>', 'support', [], 1, []);
    expect(element.querySelector('.composer-quote')).toBeNull();
  });

  it('mentions someone of the team in a note', async () => {
    await create({ chat: 'c1' });
    await click(button('Nota interna'));
    await click(button('Mencionar'));
    await vi.waitFor(() => expect(element.querySelector('.composer-person')!.textContent).toContain('Administrador · En línea'));
    await click(element.querySelector<HTMLButtonElement>('.composer-person')!);
    expect(composer().editor!.getText()).toContain('@Julia Ramos');
    expect(composer().editor!.getHTML()).toContain('class="sa-mention"');
    await click(button('Guardar nota'));
    expect(chats.reply.mock.lastCall![5]).toEqual(['u2']);
  });

  it('opens the conversation the address names, after reloading', async () => {
    await create({}, undefined, { slug: 'luz-paz' });
    expect(chats.thread).toHaveBeenCalledWith('c2');
  });

  it('draws the shape of the thread while it loads', async () => {
    chats.list.mockResolvedValueOnce([{ ...summary, shape: [
      { from: 'visitor', kind: 'image', lines: 1, quote: false, at: '2026-12-24T10:00:00Z' },
      { from: 'support', kind: 'text', lines: 3, quote: true, at: '2026-12-24T10:01:00Z' },
      { from: 'event', kind: 'event', lines: 1, quote: false, at: '2026-12-24T10:02:00Z' },
      { from: 'note', kind: 'file', lines: 1, quote: false, at: '2026-12-24T10:03:00Z' },
    ] }]);
    chats.thread.mockImplementationOnce(() => new Promise(() => undefined));
    await create();
    await click(cards()[0]!);
    expect(element.querySelectorAll('.thread-loading [data-sk-row]')).toHaveLength(3);
    expect(element.querySelector('.thread-loading .bubble-image--loading')).not.toBeNull();
    expect(element.querySelectorAll('.thread-loading .is-ours .bubble-line')).toHaveLength(3);
    expect(element.querySelector('.thread-loading .thread-event')).not.toBeNull();
    expect(element.querySelector('sa-contact-panel .sa-skr-loading')).not.toBeNull();
    // Ni el encabezado ni el panel muestran datos sueltos antes de que llegue el hilo.
    expect(element.querySelector('.thread-head')!.textContent).not.toContain('Ana López');
    expect(element.querySelector('.thread-head-loading')).not.toBeNull();
  });

  it('keeps what is written while the previous message is still on its way', async () => {
    let finish!: () => void;
    chats.reply.mockImplementationOnce((id: string) => new Promise((resolve) => (finish = () => resolve({ ...chat, id, messages: [...chat.messages] }))));
    await create({ chat: 'c1' });
    await type('<p>Primero</p>');
    button('Enviar').click();
    await fixture.whenStable();
    await click(button('Nota interna'));
    await type('<p>Lo siguiente</p>');
    finish();
    await fixture.whenStable();
    expect(composer().editor!.getText()).toBe('Lo siguiente');
    expect(element.querySelector('.composer-tab.is-active')!.textContent).toContain('Nota interna');
  });

  it('uploads the attachments before sending them', async () => {
    await create({ chat: 'c1' });
    const picker = element.querySelector<HTMLInputElement>('sa-composer input[type="file"]')!;
    const file = new File(['%PDF-1'], 'guia.pdf', { type: 'application/pdf' });
    Object.defineProperty(picker, 'files', { value: [file], configurable: true });
    picker.dispatchEvent(new Event('change'));
    await fixture.whenStable();
    expect(element.querySelector('.composer-files')!.textContent).toContain('guia.pdf');
    await click(button('Enviar'));
    expect(chats.upload).toHaveBeenCalledWith('c1', file);
    expect(chats.reply).toHaveBeenCalledWith('c1', '', 'support', ['c1/b.pdf'], undefined, []);
  });

  it('does not put a slow thread over the one opened after it', async () => {
    let finish!: (thread: ChatThread) => void;
    chats.thread.mockImplementationOnce(() => new Promise((resolve) => (finish = resolve)));
    await create();
    cards()[0]!.click();
    await click(cards()[1]!);
    finish({ ...chat, id: 'c1', messages: [{ id: 9, from: 'visitor', body: 'tarde', at: chat.createdAt }] });
    await fixture.whenStable();
    expect(element.querySelector('.thread')!.textContent).not.toContain('tarde');
  });

  it('says there is nothing right away when the API announced zero', async () => {
    chats.list.mockReturnValueOnce(new Promise(() => undefined));
    await create({}, () => TestBed.inject(SkeletonHintsStore).set({ conversations: { rows: 0 } }));
    expect(element.querySelector('.list-empty')!.textContent).toContain('Todavía no hay conversaciones');
    expect(cards()).toHaveLength(0);
  });

  it('shows who wrote each note, and keeps the logo on the older ones that never said', async () => {
    chats.thread.mockResolvedValueOnce({ ...chat, messages: [
      { id: 1, from: 'note' as const, body: 'Revisa este pedido', at: chat.createdAt, author: 'Luz Equipo', authorPhoto: 'https://files.test/luz' },
      { id: 2, from: 'note' as const, body: 'Vieja', at: chat.createdAt },
    ] });
    await create({ chat: 'c1' });
    const [mine, old] = Array.from(element.querySelectorAll('.bubble-row'));
    expect(mine!.querySelector('.bubble-author')!.textContent!.replace(/\s+/g, ' ')).toContain('Luz Equipo · Nota interna, solo la ve el equipo');
    expect(mine!.querySelector('sa-avatar img')!.getAttribute('src')).toBe('https://files.test/luz');
    expect(mine!.querySelector('.brand-face')).toBeNull();
    expect(old!.querySelector('.bubble-author')!.textContent).toContain('Nota interna · solo la ve el equipo');
    expect(old!.querySelector('.brand-face')).not.toBeNull();
  });
});
