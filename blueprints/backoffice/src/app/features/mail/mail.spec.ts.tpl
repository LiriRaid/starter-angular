import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { BUSINESS } from '@core/common/business';
import { brandInitials } from '@shared/utils/contact-face';
import { signal } from '@angular/core';
import { By } from '@angular/platform-browser';
import { ActivatedRoute, Router, convertToParamMap, provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { ChatsService } from '@shared/inbox/chats.service';
import { InboxService, type MailDraft, type MailInbox, type MailThread } from './services/inbox.service';
import { PendingService } from '@shared/inbox/pending.service';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SessionService } from '@core/session/session.service';
import { SaComposer } from '@shared/inbox/sa-composer/sa-composer';
import { SaPopover } from '@shared/components/sa-popover/sa-popover';
import { Mail } from './mail';

const inbox: MailInbox = {
  total: 2,
  summary: { unread: 1, conversations: 2, received: 3, sent: 4 },
  items: [
    { email: 'ana@example.test', name: 'Ana López', subject: 'Re: tu pedido #1001', snippet: 'Ya transferí', direction: 'in', at: '2026-12-23T16:00:00Z', unread: 1 },
    { email: 'luz@example.test', name: '', subject: 'Recibimos tu pedido #1002', snippet: 'Apartamos tus productos', direction: 'out', at: '2026-12-22T16:00:00Z', unread: 0 },
  ],
};
const message = { id: 1, direction: 'in' as const, automatic: false, subject: 'Re: tu pedido #1001', body: 'Ya transferí <b>hoy</b>', attachments: 1, at: '2026-12-23T16:00:00Z', sentAt: null, failed: false, author: null, verified: false };
const thread: MailThread = {
  // Lo enviado por el negocio siempre está verificado.
  email: 'ana@example.test',
  name: 'Ana López',
  orders: [{ id: 'o1', number: 1001, status: 'review', total: 500 }],
  messages: [{ ...message, id: 0, direction: 'out', automatic: true, subject: 'Recibimos tu pedido #1001', body: 'Apartamos tus productos', attachments: 0, sentAt: '2026-12-23T15:00:00Z', verified: true }, message],
};

describe('Mail', () => {
  let ping: () => void;
  let fixture: ComponentFixture<Mail>;
  let element: HTMLElement;
  const api = {
    list: vi.fn(async (_search: string, _page?: number) => inbox),
    thread: vi.fn(async () => thread),
    markRead: vi.fn(async () => undefined),
    reply: vi.fn(async (_email: string, draft: MailDraft) => ({ ...thread, messages: [...thread.messages, { ...message, id: 2, direction: draft.kind === 'note' ? ('note' as const) : ('out' as const), subject: draft.subject, body: draft.body, html: draft.html, attachments: 0, author: 'Gonzalo' }] })),
    upload: vi.fn(async (file: File) => ({ name: file.name, path: 'u/g.pdf', type: file.type, size: file.size, url: 'https://files.test/g' })),
    watch: vi.fn((listener: () => void) => ((ping = listener), () => undefined)),
  };
  const pending = { refresh: vi.fn(async () => undefined), reading: signal<string | null>(null) };

  // jsdom no mide texto; el editor lo pregunta para llevar el cursor a la vista.
  const rects = () => [{ top: 0, bottom: 0, left: 0, right: 0, width: 0, height: 0 }] as unknown as DOMRectList;
  Object.assign(Range.prototype, { getClientRects: rects, getBoundingClientRect: () => rects()[0] });
  Object.assign(Text.prototype, { getClientRects: rects });
  const chats = { team: vi.fn(async () => [{ id: 'u2', name: 'Julia Ramos' }]), replies: vi.fn(async () => []) };
  const create = async (manage = true, query: Record<string, string> = {}) => {
    TestBed.configureTestingModule({
      imports: [Mail],
      providers: [
        provideRouter([]),
        { provide: InboxService, useValue: api },
        { provide: ChatsService, useValue: chats },
        { provide: PendingService, useValue: pending },
        { provide: SessionService, useValue: { hasPermission: (permission: string) => manage || permission !== 'messages.manage' } },
        { provide: ActivatedRoute, useValue: { queryParamMap: of(convertToParamMap(query)), paramMap: of(convertToParamMap({})) } },
      ],
    });
    vi.spyOn(TestBed.inject(Router), 'navigate').mockResolvedValue(true);
    fixture = TestBed.createComponent(Mail);
    element = fixture.nativeElement;
    await fixture.whenStable();
  };
  const conversations = () => Array.from(element.querySelectorAll<HTMLButtonElement>('.conversation-card'));
  const openFirst = async () => {
    conversations()[0].click();
    await fixture.whenStable();
  };
  const composer = () => fixture.debugElement.query(By.directive(SaComposer)).componentInstance as SaComposer;
  const type = async (html: string) => {
    composer().editor!.commands.setContent(html, { emitUpdate: true });
    await fixture.whenStable();
  };
  const click = async (label: string) => {
    Array.from(element.querySelectorAll('button')).find((button) => (button.getAttribute('aria-label') ?? button.textContent ?? '').trim() === label)!.click();
    await fixture.whenStable();
  };

  beforeEach(() => vi.clearAllMocks());

  it('lista las conversaciones bajo su título y su número, como Conversaciones, sin cifras arriba', async () => {
    await create();
    expect(conversations()).toHaveLength(2);
    expect(conversations()[0].classList).toContain('is-unread');
    expect(conversations()[1].textContent).toContain('luz@example.test');
    expect(element.querySelector('.list-title h1')?.textContent).toBe('Buzón');
    expect(element.querySelector('.list-count')?.textContent?.trim()).toBe('2');
    expect(element.querySelector('sa-page-hero, sa-kpi-grid')).toBeNull();
    // El buscador se abre con la lupa, como en Conversaciones; al cerrarlo se olvida lo escrito.
    const panel = () => element.querySelector('.list-search')!;
    expect([panel().classList.contains('is-collapsed'), panel().hasAttribute('inert')]).toEqual([true, true]);
    await click('Buscar correo');
    expect([panel().classList.contains('is-collapsed'), panel().hasAttribute('inert')]).toEqual([false, false]);
    await click('Buscar correo');
    expect(panel().classList.contains('is-collapsed')).toBe(true);
    expect(element.textContent).toContain('Elige una conversación');
  });

  it('no admite respuesta a un correo automático: solo una nota para el equipo, y nadie esperando', async () => {
    const automatic = { ...inbox.items[0]!, email: 'no-reply@google.com', name: 'Google' };
    api.list.mockResolvedValueOnce({ ...inbox, items: [automatic] });
    api.thread.mockResolvedValueOnce({ ...thread, email: automatic.email, name: 'Google', orders: [], messages: [message] });
    await create();
    expect(conversations()[0].querySelector('.conversation-status')?.textContent).toBe('Automático');
    await openFirst();
    const tabs = Array.from(element.querySelectorAll<HTMLButtonElement>('.composer-tabs button'));
    expect(tabs.map((tab) => [tab.textContent?.trim(), tab.disabled])).toEqual([['Responder correo', true], ['Nota interna', false]]);
    expect(element.querySelector('.composer')!.classList).toContain('composer--note');
    expect(element.querySelector('.composer-blocked')?.textContent).toContain('no admite respuesta');
    expect(element.querySelector('.composer-email')).toBeNull();
    composer().reset();
    await fixture.whenStable();
    expect(element.querySelector('.composer')!.classList).toContain('composer--note');
    // Guardar la nota no reabre la respuesta.
    await type('<p>Ya revisado</p>');
    await click('Guardar nota');
    expect(element.querySelector('.composer')!.classList).toContain('composer--note');
    expect(element.querySelector('.composer-email')).toBeNull();
    // Ni se le cuenta una respuesta pendiente en los datos.
    expect(element.querySelector('sa-contact-panel')!.textContent).not.toContain('Primera respuesta');
  });

  it('abre una conversación: la marca como leída, muestra el texto tal como se escribió y sus pedidos', async () => {
    await create();
    await openFirst();
    expect(api.thread).toHaveBeenCalledWith('ana@example.test');
    expect(api.markRead).toHaveBeenCalledWith('ana@example.test');
    expect(pending.reading()).toBe('ana@example.test');
    expect(pending.refresh).toHaveBeenCalled();
    expect(conversations()[0].classList).not.toContain('is-unread');
    const messages = element.querySelectorAll('.mail-message');
    expect(messages).toHaveLength(2);
    expect(messages[0].textContent).toContain('Enviado automáticamente');
    expect(messages[1].textContent).toContain('Ya transferí <b>hoy</b>');
    expect(messages[1].querySelector('b')).toBeNull();
    expect(messages[1].textContent).toContain('1 adjunto');
    expect(messages[1].textContent).toContain('Remitente sin verificar');
    expect(messages[0].textContent).not.toContain('sin verificar');
    expect(element.querySelector('a[href="/orders?status=review&order=o1"]')?.textContent).toContain('1001');
  });

  it('muestra lo que llegó con su diseño, aparte y sin cargar nada de fuera hasta que se pide', async () => {
    const html = '<style>p{color:red}</style><p>Oferta</p><img src="https://rastro.test/pixel.gif"><script>alert(1)</script><meta http-equiv="refresh" content="0;url=https://otro.test">';
    api.thread.mockResolvedValueOnce({ ...thread, messages: [{ ...message, html }] });
    await create();
    await openFirst();
    const frame = () => element.querySelector<HTMLIFrameElement>('.mail-message __PREFIX__-mail-design iframe')!;
    expect(frame().getAttribute('sandbox')).not.toContain('allow-scripts');
    expect(frame().srcdoc).toContain("default-src 'none'");
    expect(frame().srcdoc).toContain('img-src data:;');
    expect(frame().srcdoc).toContain('color:red');
    expect(frame().srcdoc).not.toMatch(/<script|http-equiv="refresh"/);
    // El HTML de fuera nunca entra en la página: solo en su marco.
    expect(element.querySelector('.mail-message > p img, .mail-message > .mail-rich')).toBeNull();
    await click('Mostrar imágenes');
    expect(frame().srcdoc).toContain('img-src data: https:;');
  });

  it('pone las iniciales del cliente en el encabezado y en sus mensajes, y la marca en los nuestros', async () => {
    await create();
    await openFirst();
    expect(element.querySelector('.mail-head sa-avatar')!.textContent!.trim()).toBe('AL');
    const [ours, theirs] = Array.from(element.querySelectorAll<HTMLElement>('.mail-row-message'));
    expect(ours.querySelector('.brand-face')!.textContent!.trim()).toBe(brandInitials(BUSINESS.name));
    expect(theirs.querySelector('sa-avatar')!.textContent!.trim()).toBe('AL');
  });

  it('responde con el redactor en modo correo: para, asunto, formato y el diseño tal como llegará', async () => {
    await create(true, { thread: 'ana@example.test' });
    const [to, subject] = Array.from(element.querySelectorAll<HTMLInputElement>('.composer-email input'));
    expect(to.value).toBe('ana@example.test');
    expect(to.readOnly).toBe(true);
    expect(subject.value).toBe('Re: tu pedido #1001');
    await type('<p>Recibido, <strong>gracias</strong></p>');
    await click('Enviar correo');
    expect(api.reply).toHaveBeenCalledWith('ana@example.test', { subject: 'Re: tu pedido #1001', body: 'Recibido, gracias', html: '<p>Recibido, <strong>gracias</strong></p>' });
    expect(element.querySelectorAll('.mail-message')).toHaveLength(3);
    expect(element.querySelectorAll('.mail-message')[2].textContent).toContain('Por enviar');
    const design = element.querySelectorAll('.mail-message')[2].querySelector('iframe')!;
    // Sus enlaces abren en otra pestaña, sin permiso para ejecutar nada.
    expect(design.getAttribute('sandbox')).toBe('allow-same-origin allow-popups allow-popups-to-escape-sandbox');
    expect(design.srcdoc).toContain(BUSINESS.name);
    expect(design.srcdoc).toContain('<strong>gracias</strong>');
    expect(composer().editor!.getText()).toBe('');
  });

  it('quita la mención de una nota al abrir una conversación sin nada sin leer', async () => {
    await create();
    conversations()[1].click();
    await fixture.whenStable();
    expect(api.markRead).toHaveBeenCalledWith('luz@example.test');
  });

  it('busca dentro de los correos de una conversación desde el menú de la cabecera', async () => {
    await create(true, { thread: 'ana@example.test' });
    const menu = fixture.debugElement.queryAll(By.directive(SaPopover)).find((entry) => entry.nativeElement.classList.contains('thread-menu'))!.componentInstance as SaPopover;
    menu.actionSelected.emit('find');
    await fixture.whenStable();
    const input = element.querySelector<HTMLInputElement>('.mail-head input')!;
    input.value = 'transferi';
    input.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    expect(element.querySelector('.mail-row-message.is-found')!.textContent).toContain('Ya transferí');
  });

  it('muestra quién escribió cada nota, con su foto en lugar del logotipo de la tienda', async () => {
    api.thread.mockResolvedValueOnce({ ...thread, messages: [{ ...message, id: 5, direction: 'note' as const, body: 'Revisa este pedido', attachments: 0, author: 'Luz Equipo', authorPhoto: 'https://files.test/luz' }] });
    await create(true, { thread: 'ana@example.test' });
    const row = element.querySelector('.mail-row-message')!;
    expect(row.querySelector('.mail-author')!.textContent!.replace(/\s+/g, ' ')).toContain('Luz Equipo · Nota interna, solo la ve el equipo');
    expect(row.querySelector('sa-avatar img')!.getAttribute('src')).toBe('https://files.test/luz');
    expect(row.querySelector('.brand-face')).toBeNull();
  });

  it('guarda una nota para el equipo, aparte de los correos', async () => {
    await create(true, { thread: 'ana@example.test' });
    await click('Nota interna');
    expect(element.querySelector('.composer-email')).toBeNull();
    await type('<p>Ojo con este pedido</p>');
    await click('Guardar nota');
    expect(api.reply).toHaveBeenCalledWith('ana@example.test', { subject: '', body: 'Ojo con este pedido', html: '<p>Ojo con este pedido</p>', kind: 'note' });
    expect(element.querySelector('.mail-message--note')!.textContent).toContain('solo la ve el equipo');
    expect(element.querySelector('sa-contact-panel')!.textContent).toMatch(/Mensajes\s*2/);
  });

  it('muestra el nombre y la forma del hilo mientras se abre', async () => {
    api.thread.mockImplementationOnce(() => new Promise(() => undefined));
    api.list.mockResolvedValueOnce({ ...inbox, items: [{ ...inbox.items[0], shape: [
      { from: 'out', kind: 'design', lines: 2, files: 0, at: '2026-12-23T15:00:00Z' },
      { from: 'in', kind: 'text', lines: 3, files: 1, at: '2026-12-23T16:00:00Z' },
    ] }, inbox.items[1]] });
    await create();
    await openFirst();
    expect(element.querySelector('.mail-head h2')!.textContent).toContain('Ana López');
    expect(element.querySelectorAll('.mail-loading [data-sk-row]')).toHaveLength(2);
    expect(element.querySelector('.mail-loading .mail-design-loading')).not.toBeNull();
    expect(element.querySelectorAll('.mail-loading .mail-line')).toHaveLength(3);
    expect(element.querySelector('sa-contact-panel .sa-skr-loading')).not.toBeNull();
    expect(element.textContent).not.toContain('Sin conversación seleccionada');
  });

  it('no ofrece responder sin el permiso', async () => {
    await create(false, { thread: 'ana@example.test' });
    expect(element.querySelector('sa-composer')).toBeNull();
  });

  it('trae conversaciones más antiguas a petición, y las conserva al actualizar', async () => {
    api.list.mockImplementation(async (_search: string, page = 0) => ({ ...inbox, total: 3, items: page === 0 ? inbox.items : [{ ...inbox.items[1], email: 'vieja@example.test' }] }));
    await create();
    const more = () => Array.from(element.querySelectorAll('button')).find((button) => button.textContent?.includes('Ver más'));
    more()!.click();
    await fixture.whenStable();
    expect(api.list).toHaveBeenCalledWith('', 1);
    expect(conversations()).toHaveLength(3);
    expect(more()).toBeUndefined();
    ping();
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(conversations()).toHaveLength(3);
    api.list.mockImplementation(async () => inbox);
  });

  it('muestra quién escribe al lado de la conversación', async () => {
    await create(true, { thread: 'ana@example.test' });
    const panel = element.querySelector('sa-contact-panel')!.textContent!;
    for (const text of ['Ana López', 'ana@example.test', 'Correo', 'Pedido #1001']) expect(panel).toContain(text);
  });

  it('dibuja cada fila en carga según lo anunciado: quién escribió último, si se respondió, la hora y los no leídos', async () => {
    api.list.mockReturnValueOnce(new Promise(() => undefined));
    TestBed.configureTestingModule({
      imports: [Mail],
      providers: [provideRouter([]), { provide: InboxService, useValue: api }, { provide: PendingService, useValue: pending }, { provide: SessionService, useValue: { hasPermission: () => true } }, { provide: ActivatedRoute, useValue: { queryParamMap: of(convertToParamMap({})), paramMap: of(convertToParamMap({})) } }],
    });
    const at = Date.parse('2026-12-24T15:23:00');
    TestBed.inject(SkeletonHintsStore).set({ mail: { rows: 2, 'rows:0:name': 500, 'rows:0:subject': 900, 'rows:0:snippet': 1200, 'rows:0:at': at, 'rows:0:auto': 1, 'rows:0:out': 0, 'rows:0:unread': 0, 'rows:1:name': 500, 'rows:1:subject': 900, 'rows:1:snippet': 1200, 'rows:1:at': at, 'rows:1:auto': 0, 'rows:1:out': 1, 'rows:1:unread': 2 } });
    fixture = TestBed.createComponent(Mail);
    element = fixture.nativeElement;
    await fixture.whenStable();
    const rows = conversations();
    const status = rows.map((row) => row.querySelector('.conversation-status')!);
    expect(status.map((each) => [each.textContent!.trim(), !!each.closest('[data-sk-dynamic]')])).toEqual([['Automático', true], ['Respondido', true]]);
    expect(rows.map((row) => row.querySelector('.conversation-prefix')?.textContent ?? '')).toEqual(['', `${BUSINESS.name}:`]);
    expect(rows[0]!.querySelector('time')!.textContent!.trim()).toBe('24/12');
    expect(rows.map((row) => row.querySelector('.conversation-unread')?.textContent?.trim() ?? '')).toEqual(['', '2']);
  });

  it('dice de inmediato que no hay correo cuando la API anunció cero', async () => {
    api.list.mockReturnValueOnce(new Promise(() => undefined));
    TestBed.configureTestingModule({
      imports: [Mail],
      providers: [provideRouter([]), { provide: InboxService, useValue: api }, { provide: PendingService, useValue: pending }, { provide: SessionService, useValue: { hasPermission: () => true } }, { provide: ActivatedRoute, useValue: { queryParamMap: of(convertToParamMap({})), paramMap: of(convertToParamMap({})) } }],
    });
    TestBed.inject(SkeletonHintsStore).set({ mail: { rows: 0 } });
    fixture = TestBed.createComponent(Mail);
    element = fixture.nativeElement;
    await fixture.whenStable();
    expect(element.querySelector('.mail-empty')!.textContent).toContain('Todavía no hay correos');
  });

  it('dibuja cada párrafo de un correo que se abre tan largo como el real, también los renglones en blanco', async () => {
    api.thread.mockImplementationOnce(() => new Promise(() => undefined));
    api.list.mockResolvedValueOnce({ ...inbox, items: [{ ...inbox.items[0]!, shape: [{ from: 'in', kind: 'text', lines: 3, subject: '400 300', text: ['310 420', '', '900'], files: 0, at: '2026-12-23T16:00:00Z' }] }] });
    await create();
    await openFirst();
    const lines = Array.from(element.querySelectorAll<HTMLElement>('.mail-loading .mail-line'));
    expect(lines.map((line) => [line.textContent!.split(' ').length, line.hasAttribute('data-sk-dynamic')])).toEqual([[2, true], [1, false], [1, true]]);
    expect(element.querySelector('.mail-loading .mail-subject')!.textContent!.split(' ')).toHaveLength(2);
  });

  it('dibuja al menos el último correo si la lista no manda la forma', async () => {
    api.thread.mockImplementationOnce(() => new Promise(() => undefined));
    await create();
    await openFirst();
    expect(element.querySelectorAll('.mail-loading [data-sk-row]')).toHaveLength(1);
  });

  it('olvida la conversación abierta al salir', async () => {
    await create(true, { thread: 'ana@example.test' });
    fixture.destroy();
    expect(pending.reading()).toBeNull();
  });

  it('se actualiza solo cuando llega algo, y dice cuando no hay correo', async () => {
    await create();
    api.list.mockResolvedValueOnce({ items: [], total: 0, summary: { unread: 0, conversations: 0, received: 0, sent: 0 } });
    ping();
    await new Promise((resolve) => setTimeout(resolve));
    await fixture.whenStable();
    expect(element.querySelector('.mail-empty')?.textContent).toContain('Todavía no hay correos');
    expect(element.querySelector('.mail-empty sa-icon')).not.toBeNull();
  });
});
