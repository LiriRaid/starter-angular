import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, computed, effect, inject, signal, untracked, viewChild } from '@angular/core';
import { takeUntilDestroyed, toSignal } from '@angular/core/rxjs-interop';
import { FormControl, FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { debounceTime, map } from 'rxjs';

import { ChatsService, type ChatFile, type ChatMessage, type ChatStatus, type ChatSummary, type ChatThread } from '@shared/inbox/chats.service';
import { PendingService } from '@shared/inbox/pending.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { BUSINESS } from '@core/common/business';
import { SessionService } from '@core/session/session.service';
import { ORDER_STATUS } from '@shared/orders/orders.service';
import { formatPrice } from '@shared/utils/format-price';
import { SaAvatar, SaButton, SaIcon, SaPopover, SaSearch, SaSelect, SaTooltip } from '@shared/components';
import { SaMediaPreview } from '@shared/components/sa-media-preview/sa-media-preview';
import { SaComposer, type ComposedMessage, type QuotedMessage } from '@shared/components/sa-composer/sa-composer';
import { SA_COMPOSER_SOURCE } from '@shared/components/sa-composer/sa-composer.source';
import { SaContactPanel, type ContactWaiting } from '@shared/components/sa-contact-panel/sa-contact-panel';
import { SaConversationCard } from '@shared/components/sa-conversation-card/sa-conversation-card';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { SaThreadFind, shownText } from '@shared/components/sa-thread-find/sa-thread-find';
import { accentFor as avatarColor } from '@shared/utils/avatar-accent';
import { deriveInitials as initials } from '@shared/utils/derive-initials';
import { dayLabel, fullTimestamp, slugsByKey, timeAgo } from '@shared/utils/conversation-time';
import { SwipeReply } from './swipe-reply';

/** El nombre del canal, como se distinguirá de otros cuando los haya. */
const CHANNEL_CODE = 'ChatWeb-1';
/** Los canales que atiende esta pantalla; el correo tiene la suya (Buzón). */
const CHANNELS = [{ id: 'chat', label: 'Chat web', icon: 'MessagesSquare' }] as const;
type Filter = 'all' | (typeof CHANNELS)[number]['id'];
const STATUSES = [{ id: 'all', label: 'Todas' }, { id: 'open', label: 'Abiertas' }, { id: 'pending', label: 'En espera' }, { id: 'resolved', label: 'Resueltas' }] as const;
type StatusFilter = (typeof STATUSES)[number]['id'];
/** Los tres estados, con su icono y su color. */
const STATUS_OPTIONS: readonly { readonly value: ChatStatus; readonly label: string; readonly icon: string; readonly color: string }[] = [
  { value: 'open', label: 'Abierto', icon: 'MessageCircle', color: 'var(--sa-primary-color)' },
  { value: 'pending', label: 'En espera', icon: 'Clock', color: 'var(--color-amber-500)' },
  { value: 'resolved', label: 'Resuelto', icon: 'CircleCheck', color: 'var(--color-emerald-500)' },
];
const STATUS_LABELS = Object.fromEntries(STATUS_OPTIONS.map(({ value, label }) => [value, label])) as Readonly<Record<ChatStatus, string>>;
/** Lo que se anota en el hilo: cuándo se resolvió y cuándo el cliente volvió a escribir. */
const EVENTS: Readonly<Record<string, string>> = {
  resolved: 'Conversación resuelta',
  reopened: 'Conversación reabierta',
};
/** Un enlace a un adjunto dura cinco minutos: a los cuatro se pide otro. */
const LINK_MS = 4 * 60 * 1000;

/** Lo que se pinta en el hilo: el rótulo de un día, un suceso o un mensaje. */
type Entry =
  | { readonly kind: 'day' | 'event'; readonly id: string; readonly text: string }
  | { readonly kind: 'message'; readonly id: string; readonly message: ChatMessage };

/**
 * El chat web de la tienda en tres columnas: la lista, el hilo y quién es. Se responde como «Soporte <negocio>» (`BUSINESS.name`) o se
 * anota para el equipo. La dirección lleva el nombre de quien escribe, así al recargar se vuelve a la misma.
 */
@Component({
  selector: '__PREFIX__-conversations',
  imports: [FormsModule, SaAvatar, SaButton, SaComposer, SaContactPanel, SaConversationCard, SaIcon, SaMediaPreview, SaPopover, SaSearch, SaSelect, SaSkeletonRegion, SaThreadFind, SaTooltip, SwipeReply],
  templateUrl: './conversations.html',
  styleUrls: ['./conversations.css', './conversations-thread.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  // El composer menciona al equipo y usa las respuestas guardadas del chat.
  providers: [{ provide: SA_COMPOSER_SOURCE, useExisting: ChatsService }],
})
export class Conversations {
  protected readonly business = BUSINESS;
  protected readonly orderStatus = ORDER_STATUS;
  protected readonly price = formatPrice;
  private readonly chats = inject(ChatsService);
  private readonly pending = inject(PendingService);
  private readonly session = inject(SessionService);
  private readonly skeleton = inject(SkeletonRowsService);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly messages = viewChild<ElementRef<HTMLElement>>('messages');
  protected readonly messagesList = computed(() => this.messages()?.nativeElement);
  private readonly composer = viewChild(SaComposer);
  private readonly filters = viewChild(SaPopover);

  protected readonly channels = CHANNELS;
  protected readonly statuses = STATUSES;
  protected readonly statusOptions = [...STATUS_OPTIONS];
  protected readonly statusLabels = STATUS_LABELS;
  protected readonly channelCode = CHANNEL_CODE;
  protected readonly initials = initials;
  protected readonly color = avatarColor;
  protected readonly ago = timeAgo;
  protected readonly full = fullTimestamp;
  /** La foto que se mira en grande. */
  protected readonly viewing = signal<{ readonly url: string; readonly name: string } | null>(null);
  /** En pantallas angostas los datos del cliente entran deslizando. */
  protected readonly showClient = signal(false);
  protected readonly search = new FormControl('', { nonNullable: true });
  protected readonly searching = signal(false);
  /** La lupa solo se anima cuando se usa: al entrar ya está cerrada. */
  protected readonly searched = signal(false);
  protected readonly filter = signal<Filter>('all');
  protected readonly status = signal<StatusFilter>('all');
  private readonly all = signal<readonly ChatSummary[] | null>(null);
  protected readonly selected = signal<string | null>(null);
  private readonly thread = signal<ChatThread | null>(null);
  /** Buscando dentro de la conversación abierta, y el mensaje encontrado. */
  protected readonly finding = signal(false);
  protected readonly found = signal<number | null>(null);
  /** Con ancho para su columna, los datos del cliente ya están a la vista. */
  private readonly wide = signal(false);
  /** En el ancho de un teléfono el estado se ve solo con su icono. */
  protected readonly phone = signal(false);
  protected readonly menu = computed(() => [...(this.wide() ? [] : [{ id: 'info', label: 'Ver información', icon: 'Info' }]), { id: 'find', label: 'Buscar en la conversación', icon: 'Search' }]);
  protected readonly searchable = computed(() => (this.current()?.messages ?? []).filter((message) => message.from !== 'event').map((message) => ({ id: message.id, text: [message.from === 'visitor' ? message.body : shownText(message.body), ...(message.files ?? []).map((file) => file.name)].join(' ') })));
  protected readonly links = signal<Readonly<Record<string, { readonly url: string; readonly at: number }>>>({});
  protected readonly replying = signal<QuotedMessage | null>(null);
  protected readonly busy = signal(false);
  protected readonly error = signal('');
  protected readonly listError = signal('');
  protected readonly canReply = computed(() => this.session.hasPermission('messages.manage'));
  private readonly slug = toSignal(this.route.paramMap.pipe(map((params) => params.get('slug'))), { initialValue: null });
  private readonly slugs = computed(() => slugsByKey((this.all() ?? []).map((item) => ({ key: item.id, name: item.name }))));

  /** Hoy solo hay un canal: sus píldoras quedan listas para los que vengan. Las resueltas siguen en el historial. */
  protected readonly list = computed(() => (this.all() ?? []).filter((item) => this.status() === 'all' || item.status === this.status()));
  /** Cuántas hay: las cargadas o, mientras, las que anunció el API. */
  protected readonly total = computed(() => (this.all() ? this.list().length : (this.skeleton.count('conversations', 'rows') ?? 0)));
  protected readonly loading = computed(() => this.all() === null && !this.listError());
  /** Se dice «no hay» sin esperar cuando el API ya anunció cero. */
  protected readonly knownEmpty = computed(() => this.loading() && this.skeleton.count('conversations', 'rows') === 0);
  protected readonly loadingRows = computed(() => this.skeleton.pending('conversations', 'rows', { name: 'Nombre y apellido', preview: 'Último mensaje de la conversación' }, 0));

  /** El hilo abierto, solo cuando ya es el de la conversación elegida. */
  protected readonly current = computed(() => (this.thread()?.id === this.selected() ? this.thread() : null));
  private readonly summary = computed(() => this.all()?.find((item) => item.id === this.selected()) ?? null);
  /** Quién es, aun antes de que llegue el hilo. */
  protected readonly contact = computed(() => this.current() ?? this.summary());
  /** Mientras llega el hilo, su forma: la que anunció la lista (de qué lado, con foto o archivo y cuántas líneas). */
  protected readonly shapes = computed(() => {
    let day = '';
    return (this.summary()?.shape ?? []).map((item, index) => {
      const label = dayLabel(item.at);
      const first = label !== day;
      day = label;
      // La última línea, más corta, como en un párrafo.
      const widths = Array.from({ length: item.lines }, (_, line) => (line === item.lines - 1 ? 8 + (index % 3) * 3 : 22));
      return { ...item, id: index, day: first ? label : '', widths };
    });
  });
  protected readonly firstReply = computed(() => this.current()?.messages.find((message) => message.from === 'support')?.at ?? null);

  protected readonly entries = computed<readonly Entry[]>(() => {
    const entries: Entry[] = [];
    let day = '';
    for (const message of this.current()?.messages ?? []) {
      const label = dayLabel(message.at);
      if (message.from === 'event' && !EVENTS[message.body]) continue;
      if (label !== day) entries.push({ kind: 'day', id: `day-${message.id}`, text: (day = label) });
      entries.push(
        message.from === 'event'
          ? { kind: 'event', id: `m-${message.id}`, text: EVENTS[message.body]! }
          : { kind: 'message', id: `m-${message.id}`, message },
      );
    }
    return entries;
  });

  /** De qué lado está la espera y desde cuándo. */
  protected readonly waiting = computed<ContactWaiting | null>(() => {
    const thread = this.current();
    if (!thread) return null;
    const last = [...thread.messages].reverse();
    if (thread.status === 'resolved') {
      const event = last.find((message) => message.from === 'event' && message.body === 'resolved');
      return event ? { kind: 'resolved', since: event.at } : null;
    }
    const said = last.find((message) => message.from === 'visitor' || message.from === 'support');
    if (!said) return null;
    return { kind: thread.status === 'pending' ? 'pending' : said.from === 'visitor' ? 'agent' : 'customer', since: said.at };
  });

  constructor() {
    this.watchWidth();
    void this.load();
    this.search.valueChanges.pipe(debounceTime(300), takeUntilDestroyed()).subscribe(() => void this.load());
    const destroy = inject(DestroyRef);
    destroy.onDestroy(this.chats.watch(() => void this.refresh()));
    // Lo que llegue a la conversación abierta ya se está viendo: no avisa.
    destroy.onDestroy(() => this.pending.reading.set(null));
    // La campana llega con el chat que hay que abrir.
    this.route.queryParamMap.pipe(takeUntilDestroyed()).subscribe((query) => {
      const id = query.get('chat');
      if (id) void this.open(id);
    });
    // Al recargar, la dirección dice cuál estaba abierta.
    effect(() => {
      const slug = this.slug();
      const slugs = this.slugs();
      if (!slug) return;
      const found = [...slugs].find(([, value]) => value === slug)?.[0];
      if (found && found !== untracked(this.selected)) untracked(() => void this.open(found));
    });
    // Una conversación se abre por su final, que es lo último que pasó; su forma, también.
    effect(() => {
      if (this.entries().length || this.shapes().length) untracked(() => this.toEnd());
    });
  }

  protected toEnd(): void {
    setTimeout(() => {
      const element = this.messages()?.nativeElement;
      if (element) element.scrollTop = element.scrollHeight;
    });
  }

  protected toggleSearch(): void {
    this.searched.set(true);
    this.searching.update((open) => !open);
    if (!this.searching() && this.search.value) this.search.setValue('');
  }

  protected async open(id: string): Promise<void> {
    if (this.selected() !== id) {
      this.stopFinding();
      this.composer()?.reset();
      this.replying.set(null);
      this.showClient.set(false);
    }
    this.selected.set(id);
    this.pending.reading.set(id);
    this.error.set('');
    await this.read(id);
    this.address(id);
  }

  /** Lo nuestro que quien escribe ya vio. */
  protected seen(message: ChatMessage): boolean {
    const read = this.current()?.visitorReadAt;
    return !!read && new Date(message.at) <= new Date(read);
  }

protected menuAction(action: string): void {
    if (action === 'info') this.showClient.set(true);
    else this.finding.set(true);
  }

  protected showFound(id: number | null): void {
    this.found.set(id);
    if (id !== null) this.messages()?.nativeElement.querySelector(`[data-message="${id}"]`)?.scrollIntoView?.({ block: 'center' });
  }

  protected stopFinding(): void {
    this.finding.set(false);
    this.found.set(null);
  }

  private watchWidth(): void {
    const host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
    if (typeof ResizeObserver === 'undefined') return;
    const observer = new ResizeObserver(() => {
      this.wide.set(host.clientWidth > 70 * 16);
      this.phone.set(host.clientWidth <= 44 * 16);
    });
    observer.observe(host);
    inject(DestroyRef).onDestroy(() => observer.disconnect());
  }

  protected close(): void {
    this.stopFinding();
    this.showClient.set(false);
    this.selected.set(null);
    this.pending.reading.set(null);
    void this.router.navigate(['/conversations'], { replaceUrl: true });
  }

  protected chooseStatus(status: StatusFilter): void {
    this.status.set(status);
    this.filters()?.hide();
  }

  protected author(from: ChatMessage['from']): string {
    return from === 'visitor' ? (this.current()?.name ?? '') : from === 'note' ? 'Nota interna' : `Soporte ${BUSINESS.name}`;
  }

  protected reply(message: ChatMessage): void {
    if (!this.canReply()) return;
    const text = message.from === 'visitor' ? message.body : new DOMParser().parseFromString(message.body, 'text/html').body.textContent;
    this.replying.set({ id: message.id, author: this.author(message.from), preview: (text || message.files?.[0]?.name || '').slice(0, 140), note: message.from === 'note' });
  }

  /** La cita lleva al mensaje que cita. */
  protected goTo(id: number): void {
    this.messages()?.nativeElement.querySelector(`[data-message="${id}"]`)?.scrollIntoView({ behavior: 'smooth', block: 'center' });
  }

  protected size(file: ChatFile): string {
    return `${Math.max(1, Math.round(file.size / 1024))} KB`;
  }

  protected async changeStatus(status: unknown, picker: SaSelect): Promise<void> {
    const id = this.selected();
    if (!id || status === this.current()?.status) return;
    await this.change(id, () => this.chats.setStatus(id, status as ChatStatus));
    // Si no se guardó, el selector vuelve a lo que hay.
    if (this.selected() === id) picker.writeValue(this.current()?.status);
  }

  protected async send(message: ComposedMessage): Promise<void> {
    const id = this.selected();
    if (!id) return;
    await this.change(id, async () => {
      const files = await Promise.all(message.files.map((file) => this.chats.upload(id, file)));
      return this.chats.reply(id, message.body, message.kind, files.map((file) => file.path), message.replyTo, message.mentions);
    }, () => {
      this.composer()?.sent();
      if (this.replying()?.id === message.replyTo) this.replying.set(null);
    });
  }

  private async change(id: string, action: () => Promise<ChatThread>, done?: () => void): Promise<void> {
    if (this.busy()) return;
    this.busy.set(true);
    this.error.set('');
    try {
      const thread = await action();
      // Si entretanto se abrió otra conversación, lo suyo no se toca.
      if (this.selected() === id) {
        this.show(thread);
        done?.();
      }
      await this.load();
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo completar.');
    } finally {
      this.busy.set(false);
    }
  }

  private address(id: string): void {
    const slug = this.slugs().get(id);
    if (slug && this.selected() === id && slug !== this.slug()) void this.router.navigate(['/conversations', slug], { replaceUrl: true });
  }

  private show(thread: ChatThread): void {
    this.thread.set(thread);
    for (const file of thread.messages.flatMap((message) => message.files ?? [])) void this.link(file.path);
  }

  private async link(path: string): Promise<void> {
    if (Date.now() - (this.links()[path]?.at ?? 0) < LINK_MS) return;
    const url = await this.chats.fileUrl(path).catch(() => null);
    if (url) this.links.update((links) => ({ ...links, [path]: { url, at: Date.now() } }));
  }

  private async load(): Promise<void> {
    try {
      const search = this.search.value.trim();
      const chats = await this.chats.list(search);
      if (search !== this.search.value.trim()) return;
      this.all.set(chats);
      this.listError.set('');
      if (!search) this.skeleton.learn('conversations', { rows: chats.map(({ name, preview, count }) => ({ name, preview, count: count ?? 0 })) });
    } catch (failure) {
      this.listError.set(failure instanceof Error ? failure.message : 'No se pudieron cargar las conversaciones.');
    }
  }

  private async read(id: string): Promise<void> {
    try {
      const thread = await this.chats.thread(id);
      if (this.selected() !== id) return;
      this.show(thread);
      if (this.all()?.find((item) => item.id === id)?.unread !== 0) {
        await this.load();
        await this.pending.refresh();
      }
    } catch (failure) {
      if (this.selected() === id) this.error.set(failure instanceof Error ? failure.message : 'No se pudo abrir la conversación.');
    }
  }

  private async refresh(): Promise<void> {
    await this.load();
    const id = this.selected();
    if (id) await this.read(id);
  }
}
