import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, computed, effect, inject, signal, untracked, viewChild } from '@angular/core';
import { takeUntilDestroyed, toSignal } from '@angular/core/rxjs-interop';
import { FormControl } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { debounceTime, map } from 'rxjs/operators';

import { InboxService, type MailInbox, type MailMessage, type MailThread } from '@shared/inbox/inbox.service';
import { PendingService } from '@shared/inbox/pending.service';
import { ORDER_STATUS } from '@shared/orders/orders.service';
import { BUSINESS } from '@core/common/business';
import { ChatsService } from '@shared/inbox/chats.service';
import { SA_COMPOSER_SOURCE } from '@shared/components/sa-composer/sa-composer.source';
import { formatPrice } from '@shared/utils/format-price';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SessionService } from '@core/session/session.service';
import { SaAvatar, SaButton, SaIcon, SaTooltip } from '@shared/components';
import { SaMediaPreview } from '@shared/components/sa-media-preview/sa-media-preview';
import { SaComposer, type ComposedMessage } from '@shared/components/sa-composer/sa-composer';
import { SaContactPanel, type ContactWaiting } from '@shared/components/sa-contact-panel/sa-contact-panel';
import { SaConversationCard } from '@shared/components/sa-conversation-card/sa-conversation-card';
import { accentFor as avatarColor } from '@shared/utils/avatar-accent';
import { deriveInitials as initials } from '@shared/utils/derive-initials';
import { isNoReply } from './no-reply';
import { dayLabel, fullTimestamp, slugsByKey, timeAgo } from '@shared/utils/conversation-time';
import { SaSearch } from '@shared/components/sa-search/sa-search';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { SaPopover } from '@shared/components/sa-popover/sa-popover';
import { SaThreadFind } from '@shared/components/sa-thread-find/sa-thread-find';
import { AlertService } from '@shared/services/alert.service';
import { MailDesign } from './mail-design';

/** El asunto de una respuesta: el del último correo, con un solo «Re:». */
function replySubject(thread: MailThread): string {
  const last = thread.messages.filter((message) => message.direction !== 'note').at(-1)?.subject ?? '';
  return (!last ? '' : /^re:/i.test(last) ? last : `Re: ${last}`).slice(0, 300);
}

/** El buzón de correo del negocio: lo que escriben los clientes y lo que se les envía, por persona. */
@Component({
  selector: '__PREFIX__-mail',
  imports: [MailDesign, RouterLink, SaAvatar, SaButton, SaComposer, SaContactPanel, SaConversationCard, SaIcon, SaMediaPreview, SaPopover, SaSearch, SaSkeletonRegion, SaThreadFind, SaTooltip],
  templateUrl: './mail.html',
  styleUrls: ['./mail.css', './mail-thread.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  // Las notas del buzón mencionan al mismo equipo del chat.
  providers: [{ provide: SA_COMPOSER_SOURCE, useExisting: ChatsService }],
})
export class Mail {
  protected readonly business = BUSINESS;
  protected readonly price = formatPrice;
  private readonly alerts = inject(AlertService);
  private readonly api = inject(InboxService);
  private readonly pending = inject(PendingService);
  private readonly session = inject(SessionService);
  private readonly skeleton = inject(SkeletonRowsService);
  private readonly list = viewChild<ElementRef<HTMLElement>>('messages');
  protected readonly messagesList = computed(() => this.list()?.nativeElement);
  private readonly composer = viewChild(SaComposer);

  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  protected readonly statusNames = ORDER_STATUS;
  protected readonly isNoReply = isNoReply;
  protected readonly ago = timeAgo;
  protected readonly full = fullTimestamp;
  /** La foto adjunta que se mira en grande. */
  protected readonly viewing = signal<{ readonly url: string; readonly name: string } | null>(null);
  /** En pantallas angostas los datos del cliente entran deslizando. */
  protected readonly showClient = signal(false);
  private readonly slug = toSignal(this.route.paramMap.pipe(map((params) => params.get('slug'))), { initialValue: null });
  private readonly slugs = computed(() => slugsByKey((this.inbox()?.items ?? []).map((item) => ({ key: item.email, name: item.name || item.email.split('@')[0]! }))));
  protected readonly canReply = computed(() => this.session.hasPermission('messages.manage'));
  protected readonly search = new FormControl('');
  protected readonly searching = signal(false);
  /** La lupa solo se anima cuando se usa: al entrar ya está cerrada. */
  protected readonly searched = signal(false);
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

  /** Mientras llega el hilo, su forma: la que anunció la lista (de qué lado, con diseño o texto y cuántas líneas). */
  protected readonly shapes = computed(() => {
    let day = '';
    return (this.row()?.shape ?? []).map((item, index) => {
      const label = dayLabel(item.at);
      const first = label !== day;
      day = label;
      // El API dice cuántas letras tiene cada renglón (cada una, unos 0,45rem); sin eso, renglones parejos.
      const widths = item.widths?.map((letters) => Math.round(letters * 45) / 100) ?? Array.from({ length: item.lines }, (_, line) => (line === item.lines - 1 ? 9 + (index % 3) * 3 : 24));
      return { ...item, id: index, day: first ? label : '', widths, attached: Array.from({ length: item.files }, (_, file) => file) };
    });
  });

  /** Se dice «no hay» sin esperar cuando el API ya anunció cero. */
  protected readonly knownEmpty = computed(() => this.skeleton.count('mail', 'rows') === 0);
  protected readonly loadingRows = computed(() => this.skeleton.pending('mail', 'rows', { name: 'Nombre y apellido', subject: 'Asunto del correo' }, 0));
  constructor() {
    this.watchWidth();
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

  protected toggleSearch(): void {
    this.searched.set(true);
    this.searching.update((open) => !open);
    if (!this.searching() && this.search.value) this.search.setValue('');
  }

  protected toEnd(): void {
    setTimeout(() => {
      const element = this.list()?.nativeElement;
      if (element) element.scrollTop = element.scrollHeight;
    });
  }

  /** Las iniciales y el color de quien escribe. */
  protected readonly initials = initials;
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

/** Buscando dentro de la conversación abierta, y el mensaje encontrado. */
  protected readonly finding = signal(false);
  protected readonly found = signal<number | null>(null);
  /** Con ancho para su columna, los datos del cliente ya están a la vista. */
  private readonly wide = signal(false);
  protected readonly menu = computed(() => [...(this.wide() ? [] : [{ id: 'info', label: 'Ver información', icon: 'Info' }]), { id: 'find', label: 'Buscar en la conversación', icon: 'Search' }]);
  protected readonly searchable = computed(() => (this.thread()?.messages ?? []).map((message) => ({ id: message.id, text: [message.subject, message.body, ...(message.files ?? []).map((file) => file.name)].join(' ') })));

  protected menuAction(action: string): void {
    if (action === 'info') this.showClient.set(true);
    else this.finding.set(true);
  }

  protected showFound(id: number | null): void {
    this.found.set(id);
    if (id !== null) this.list()?.nativeElement.querySelector(`[data-message="${id}"]`)?.scrollIntoView?.({ block: 'center' });
  }

  protected stopFinding(): void {
    this.finding.set(false);
    this.found.set(null);
  }

  private watchWidth(): void {
    const host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
    if (typeof ResizeObserver === 'undefined') return;
    const observer = new ResizeObserver(() => this.wide.set(host.clientWidth > 70 * 16));
    observer.observe(host);
    inject(DestroyRef).onDestroy(() => observer.disconnect());
  }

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
      const search = (this.search.value ?? '').trim().slice(0, 80);
      const [first, ...rest] = await Promise.all(Array.from({ length: this.pages }, (_, page) => this.api.list(search, page)));
      if (request !== this.latestList) return;
      const inbox = { ...first, items: [first, ...rest].flatMap((page) => page.items) };
      this.inbox.set(inbox);
      if (!this.search.value) this.skeleton.learn('mail', { rows: first.items.map((item) => ({ name: item.name || item.email, subject: item.subject })) });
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
