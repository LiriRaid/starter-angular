import { ChangeDetectionStrategy, Component, DestroyRef, computed, effect, inject, signal, untracked, viewChild } from '@angular/core';
import { takeUntilDestroyed, toSignal } from '@angular/core/rxjs-interop';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { debounceTime, map } from 'rxjs/operators';

import { InboxService, type MailInbox, type MailMessage, type MailShape, type MailThread } from './services/inbox.service';
import { mailShapes } from './mail-shape';
import { paragraphFillers } from '@shared/inbox/thread-shape';
import { fillerShape, shapeOf } from '@shared/utils/skeleton-rows';
import { InboxScreen } from '@shared/inbox/inbox-screen';
import { PendingService } from '@shared/inbox/pending.service';
import { ORDER_STATUS } from '@shared/orders/orders.service';
import { BUSINESS } from '@core/common/business';
import { formatPrice } from '@shared/utils/format-price';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SessionService } from '@core/session/session.service';
import { SaAvatar, SaButton, SaIcon, SaTooltip } from '@shared/components';
import { SaMediaPreview } from '@shared/components/sa-media-preview/sa-media-preview';
import { SaComposer, type ComposedMessage } from '@shared/inbox/sa-composer/sa-composer';
import { SaContactPanel, type ContactWaiting } from '@shared/inbox/sa-contact-panel/sa-contact-panel';
import { SaConversationCard } from '@shared/components/sa-conversation-card/sa-conversation-card';
import { avatarColor, brandInitials, initials } from '@shared/utils/contact-face';
import { isNoReply } from './no-reply';
import { dayLabel, fullTimestamp, slugsByKey, timeAgo } from '@shared/utils/conversation-time';
import { SaSearch } from '@shared/components/sa-search/sa-search';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { SaPopover } from '@shared/components/sa-popover/sa-popover';
import { SaThreadFind } from '@shared/components/sa-thread-find/sa-thread-find';
import { AlertService } from '@shared/services/alert.service';
import { MailDesign } from './mail-design';
import { SaNativeButton } from '@shared/components/sa-button/sa-native-button';

/** El asunto de una respuesta: el del último correo, con un solo «Re:». */
function replySubject(thread: MailThread): string {
  const last = thread.messages.filter((message) => message.direction !== 'note').at(-1)?.subject ?? '';
  return (!last ? '' : /^re:/i.test(last) ? last : `Re: ${last}`).slice(0, 300);
}

/** Quién firma una nota interna; las antiguas no lo guardaban. */
const noteAuthor = (author?: string | null): string => (author ? `${author} · Nota interna, solo la ve el equipo` : 'Nota interna · solo la ve el equipo');

/** El buzón de correo del negocio: lo que escriben los clientes y lo que se les envía, por persona. */
@Component({
  selector: '__PREFIX__-mail',
  imports: [SaNativeButton, MailDesign, RouterLink, SaAvatar, SaButton, SaComposer, SaContactPanel, SaConversationCard, SaIcon, SaMediaPreview, SaPopover, SaSearch, SaSkeletonRegion, SaThreadFind, SaTooltip],
  templateUrl: './mail.html',
  styleUrls: ['../../shared/inbox/inbox-screen.css', './mail.css', './mail-thread.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  // Las notas del buzón mencionan al mismo equipo del chat.
})
export class Mail extends InboxScreen {
  protected readonly business = BUSINESS;
  protected readonly price = formatPrice;
  private readonly alerts = inject(AlertService);
  private readonly api = inject(InboxService);
  private readonly pending = inject(PendingService);
  private readonly session = inject(SessionService);
  private readonly skeleton = inject(SkeletonRowsService);
  private readonly composer = viewChild(SaComposer);

  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  protected readonly statusNames = ORDER_STATUS;
  protected readonly isNoReply = isNoReply;
  protected readonly ago = timeAgo;
  protected readonly noteAuthor = noteAuthor;
  protected readonly full = fullTimestamp;
  private readonly slug = toSignal(this.route.paramMap.pipe(map((params) => params.get('slug'))), { initialValue: null });
  private readonly slugs = computed(() => slugsByKey((this.inbox()?.items ?? []).map((item) => ({ key: item.email, name: item.name || item.email.split('@')[0]! }))));
  protected readonly canReply = computed(() => this.session.hasPermission('messages.manage'));
  protected readonly inbox = signal<MailInbox | null>(null);
  protected readonly selected = signal<string | null>(null);
  protected readonly thread = signal<MailThread | null>(null);
  protected readonly sending = signal(false);
  protected readonly error = signal('');
  protected readonly problem = signal('');
  private latestList = 0;
  private latestThread = 0;
  /** Cuántas páginas de 30 conversaciones se han pedido: al refrescar se vuelven a traer todas. */
  private pages = 1;
  protected readonly hasMore = computed(() => (this.inbox()?.items.length ?? 0) < (this.inbox()?.total ?? 0));

  /** Quién es el de la conversación abierta, aun antes de que llegue: lo dice su fila. */
  private readonly row = computed(() => this.inbox()?.items.find((item) => item.email === this.selected()) ?? null);
  protected readonly name = computed(() => this.thread()?.name || this.row()?.name || this.selected() || '');
  protected readonly photo = computed(() => this.thread()?.photo ?? this.row()?.photo ?? null);
  protected readonly subject = computed(() => (this.thread() ? replySubject(this.thread()!) : ''));

  /** La forma de los hilos ya abiertos, por si la lista no la manda. */
  private readonly seenShapes = signal<Readonly<Record<string, readonly MailShape[]>>>({});
  /** La forma del hilo elegido: la que anunció la lista, la de la última vez que se abrió o, al menos, su último correo. */
  private readonly shape = computed<readonly MailShape[]>(() => {
    const row = this.row();
    if (!row) return [];
    return row.shape ?? this.seenShapes()[row.email] ?? [{ from: row.direction, kind: 'text', lines: 1, text: [shapeOf(row.snippet)], subject: shapeOf(row.subject || '(sin asunto)'), files: 0, at: row.at }];
  });
  /** Los correos y los pedidos que se dibujan mientras llegan. */
  protected readonly pendingCount = computed(() => this.shape().filter((item) => item.from !== 'note').length);
  protected readonly pendingSince = computed(() => this.shape().find((item) => item.from !== 'note')?.at ?? null);
  protected readonly pendingReply = computed(() => this.shape().find((item) => item.from === 'out' && !item.automatic)?.at ?? null);
  protected readonly pendingOrders = computed(() => Array.from({ length: this.row()?.orders ?? 0 }, (_, index) => index));
  /** Mientras llega el hilo, sus mismos correos con relleno en lugar de cada texto. */
  protected readonly shapes = computed(() => {
    let day = '';
    const person = fillerShape(shapeOf(this.name() || 'Nombre y apellido'));
    return this.shape().map((item, index) => {
      const label = dayLabel(item.at);
      const first = label !== day;
      day = label;
      const by = item.author && fillerShape(item.author);
      return {
        ...item,
        id: index,
        day: first ? label : '',
        author: item.from === 'in' ? person : item.from === 'out' ? BUSINESS.name : noteAuthor(by),
        subject: fillerShape(item.subject ?? shapeOf('Asunto del correo')),
        paragraphs: paragraphFillers(item),
        // Lo que se envió dice en qué quedó.
        state: item.from !== 'out' ? '' : item.automatic ? 'Enviado automáticamente' : by ? `Respondió ${by}` : 'Enviado',
        attached: Array.from({ length: item.files }, (_, file) => file),
      };
    });
  });

  /** Se dice «no hay» sin esperar cuando el API ya anunció cero. */
  protected readonly knownEmpty = computed(() => this.skeleton.count('mail', 'rows') === 0);
  /** Cada fila con lo que el API anunció: quién habló al final, si ya se le respondió, la hora y lo que falta leer. */
  protected readonly loadingRows = computed(() =>
    this.skeleton
      .pending('mail', 'rows', { name: 'Nombre y apellido', subject: 'Asunto del correo', snippet: 'Lo último que se escribió', at: 0, out: false, auto: false, unread: 0 }, 0)
      .map((row) => ({ ...row, at: row.at ? new Date(row.at).toISOString() : '' })),
  );
  /** En qué quedó una conversación de correo. */
  protected readonly statusOf = (automatic: boolean, ours: boolean): string => (automatic ? 'Automático' : ours ? 'Respondido' : 'Sin responder');
  constructor() {
    super();
    void this.load();
    this.search.valueChanges.pipe(debounceTime(300), takeUntilDestroyed()).subscribe(() => {
      this.pages = 1;
      void this.load();
    });
    inject(DestroyRef).onDestroy(() => this.pending.reading.set(null));
    // La campana y los avisos llegan con la conversación que hay que abrir.
    this.route.queryParamMap.pipe(takeUntilDestroyed())
      .subscribe((query) => {
        const email = query.get('thread');
        if (email) void this.open(email);
      });
    inject(DestroyRef).onDestroy(this.api.watch(() => void this.refresh()));
    // Al recargar, la dirección dice cuál estaba abierta.
    effect(() => {
      const slug = this.slug();
      const slugs = this.slugs();
      if (!slug) return;
      const found = [...slugs].find(([, value]) => value === slug)?.[0];
      if (found && found !== untracked(this.selected)) untracked(() => void this.open(found));
    });
    // Una conversación se abre por su final, que es lo último que pasó.
    effect(() => {
      if (this.thread() || this.shapes().length) untracked(() => this.toEnd());
    });
  }

  /** Las iniciales y el color de quien escribe. */
  protected readonly initials = initials;
  protected readonly businessInitials = brandInitials(BUSINESS.name);
  protected readonly color = avatarColor;
  protected readonly face = computed(() => initials(this.name()));
  protected readonly tint = computed(() => avatarColor(this.name()));

  /** Cada mensaje con el rótulo de su día cuando cambia. */
  protected readonly dated = computed(() => {
    let day = '';
    return (this.thread()?.messages ?? []).map((message) => {
      const label = dayLabel(message.at);
      const first = label !== day;
      day = label;
      return { message, day: first ? label : '' };
    });
  });
  /** Las notas del equipo no cuentan como correo. */
  private readonly mails = computed(() => (this.thread()?.messages ?? []).filter((message) => message.direction !== 'note'));
  protected readonly count = computed(() => this.mails().length);
  /** De qué lado está la espera: del último correo. */
  protected readonly waiting = computed<ContactWaiting | null>(() => {
    const last = this.mails().at(-1);
    // A un remitente automático no se le debe respuesta.
    return last && !isNoReply(this.selected() ?? '') ? { kind: last.direction === 'in' ? 'agent' : 'customer', since: last.at } : null;
  });

  /** Para el panel: desde cuándo se escriben y cuándo se respondió por primera vez a mano. */
  protected readonly since = computed(() => this.mails()[0]?.at ?? null);
  protected readonly firstReply = computed(() => this.mails().find((message) => message.direction === 'out' && !message.automatic)?.at ?? null);

  protected readonly searchable = computed(() => (this.thread()?.messages ?? []).map((message) => ({ id: message.id, text: [message.subject, message.body, ...(message.files ?? []).map((file) => file.name)].join(' ') })));

  protected state(message: MailMessage): string {
    if (message.direction !== 'out') return '';
    if (message.automatic) return 'Enviado automáticamente';
    if (!message.sentAt) return message.failed ? 'No se pudo enviar' : 'Por enviar';
    return message.author ? `Respondió ${message.author}` : 'Enviado';
  }

  protected async load(): Promise<void> {
    const request = ++this.latestList;
    this.error.set('');
    try {
      const search = this.search.value.trim().slice(0, 80);
      const [first, ...rest] = await Promise.all(Array.from({ length: this.pages }, (_, page) => this.api.list(search, page)));
      if (request !== this.latestList) return;
      const inbox = { ...first, items: [first, ...rest].flatMap((page) => page.items) };
      this.inbox.set(inbox);
      if (!this.search.value) {
        const seen = first.items.map((item) => ({ name: item.name || item.email, subject: item.subject || '(sin asunto)', snippet: item.snippet, at: Date.parse(item.at) || 0, out: item.direction === 'out', auto: isNoReply(item.email), unread: item.unread }));
        this.skeleton.learn('mail', { rows: seen });
      }
    } catch (failure) {
      if (request === this.latestList) this.error.set(failure instanceof Error ? failure.message : 'No se pudo cargar el buzón.');
    }
  }

  protected more(): void {
    this.pages++;
    void this.load();
  }

  protected async open(email: string): Promise<void> {
    if (this.selected() !== email) {
      this.stopFinding();
      this.thread.set(null);
      this.composer()?.reset();
      this.showClient.set(false);
    }
    this.selected.set(email);
    this.pending.reading.set(email);
    this.problem.set('');
    await this.read(email);
    const slug = this.slugs().get(email);
    if (slug && this.selected() === email && slug !== this.slug()) void this.router.navigate(['/mail', slug], { replaceUrl: true });
  }

  protected close(): void {
    this.stopFinding();
    this.showClient.set(false);
    this.latestThread++;
    this.selected.set(null);
    this.pending.reading.set(null);
    this.thread.set(null);
    void this.router.navigate(['/mail'], { replaceUrl: true });
  }

  private async refresh(): Promise<void> {
    await this.load();
    const email = this.selected();
    if (email) await this.read(email);
  }

  private async read(email: string): Promise<void> {
    const request = ++this.latestThread;
    try {
      const thread = await this.api.thread(email);
      if (request !== this.latestThread) return;
      this.thread.set(thread);
      this.seenShapes.update((seen) => ({ ...seen, [email]: mailShapes(thread.messages) }));
      // Siempre: puede traer una mención en una nota aunque no haya correos sin leer. La base solo avisa si algo cambió.
      await this.api.markRead(email);
      this.inbox.update((inbox) => inbox && { ...inbox, items: inbox.items.map((item) => (item.email === email ? { ...item, unread: 0 } : item)) });
      void this.pending.refresh();
    } catch (failure) {
      if (request === this.latestThread) this.problem.set(failure instanceof Error ? failure.message : 'No se pudo abrir la conversación.');
    }
  }

  protected async send(message: ComposedMessage): Promise<void> {
    const email = this.selected();
    if (!email || this.sending()) return;
    this.sending.set(true);
    this.problem.set('');
    const note = message.kind === 'note';
    try {
      const files = await Promise.all(message.files.map((file) => this.api.upload(file)));
      const thread = await this.api.reply(email, {
        subject: note ? '' : message.subject,
        body: message.text || files.map((file) => file.name).join(', '),
        ...(message.body && { html: message.body }),
        ...(files.length && { files }),
        ...(note && { kind: 'note' as const, ...(message.mentions.length && { mentions: message.mentions }) }),
      });
      this.alerts.showSuccess(note ? 'Nota guardada' : 'Respuesta enviada', note ? 'Solo la ve el equipo.' : email);
      if (this.selected() !== email) return;
      this.thread.set(thread);
      this.composer()?.sent();
      void this.load();
    } catch (failure) {
      this.problem.set(failure instanceof Error ? failure.message : 'No se pudo enviar.');
      this.alerts.showError(note ? 'No se guardó la nota' : 'No se envió la respuesta', this.problem());
    } finally {
      this.sending.set(false);
    }
  }
}
