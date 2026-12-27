import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, DOCUMENT, DestroyRef, ElementRef, afterNextRender, booleanAttribute, computed, effect, inject, input, signal, untracked, viewChild } from '@angular/core';

import { SaButton } from '../../components/sa-button/sa-button';
import { SaIcon } from '../../components/sa-icon/sa-icon';
import { SaInput } from '../../components/sa-input/sa-input';
import { SaPopover, type SaPopoverActionItem } from '../../components/sa-popover/sa-popover';
import { SaTextarea } from '../../components/sa-textarea/sa-textarea';
import { SaTooltip } from '../../components/sa-tooltip/sa-tooltip.directive';
import { askToNotify, away, chime, notifyAway } from '../../utils/attention';
import { dayLabel } from '../../utils/conversation-time';
import { CHAT_FILE_TYPES, MAX_CHAT_FILE_BYTES, STORE_CHAT, type ChatFile, type ChatHistory, type ChatSession } from './chat-port';

const EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
const ATTACH: readonly SaPopoverActionItem[] = [
  { id: 'photo', label: 'Añadir foto', icon: 'Image' },
  { id: 'pdf', label: 'Adjuntar PDF', icon: 'FileText' },
];

/** El botón flotante del chat y su panel: preguntar sin registrarse, y ver la respuesta al momento. */
@Component({
  selector: '__PREFIX__-store-chat',
  imports: [DatePipe, SaButton, SaIcon, SaInput, SaPopover, SaTextarea, SaTooltip],
  templateUrl: './store-chat.html',
  styleUrl: './store-chat.css',
  host: { '[class.is-contained]': 'contained()', '(document:visibilitychange)': 'turned.update(times => times + 1)' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreChat {
  private readonly port = inject(STORE_CHAT);
  private readonly document = inject(DOCUMENT);
  /** Cambia al ocultar o volver a la pestaña. */
  protected readonly turned = signal(0);
  private readonly messages = viewChild<ElementRef<HTMLElement>>('messages');
  /** Dentro de un marco (la vista previa) en vez de pegado a la ventana. */
  readonly contained = input(false, { transform: booleanAttribute });
  /** Los de la sección «Chat» del diseño. */
  readonly heading = input('Soporte');
  readonly subheading = input('');
  readonly logo = input('');
  /** Se abre solo: lo pulsaron antes de que terminara de cargar. */
  readonly startOpen = input(false);
  protected readonly style = this.port.colors;
  protected readonly attachItems = ATTACH;
  protected readonly open = signal(false);
  protected readonly session = signal<ChatSession | null>(this.port.stored());
  protected readonly thread = signal<ChatHistory | null>(null);
  protected readonly name = signal('');
  protected readonly email = signal('');
  protected readonly draft = signal('');
  protected readonly busy = signal(false);
  protected readonly error = signal('');
  protected readonly files = signal<readonly File[]>([]);
  protected readonly accept = signal('image/jpeg,image/png,image/webp');
  /** El enlace de cada archivo del hilo. */
  protected readonly links = signal<Readonly<Record<string, string>>>({});
  protected readonly customer = computed(() => this.port.customer() ?? null);
  /** El nombre de la cuenta: el de Google o, sin él, el que guardó en sus datos. */
  private readonly savedName = signal('');
  protected readonly accountName = computed(() => this.customer()?.name || this.savedName());
  private signedIn = false;
  private shown = 0;
  /** La última respuesta ya conocida de la conversación abierta: solo avisa lo que llega después. */
  private heard: { readonly id: string; readonly message: number } | null = null;
  /** Pidió un chat nuevo: se ve limpio aunque la anterior siga guardada. */
  private readonly restarted = signal(false);
  /** Finalizada: otro día ya se entra limpio; el mismo día se ve lo hablado con «Nuevo chat». */
  private readonly ended = computed(() => {
    const thread = this.thread();
    if (thread?.status !== 'resolved') return '';
    return [...thread.messages].reverse().find((message) => message.from === 'event')?.at ?? '';
  });
  protected readonly fresh = computed(() => this.thread()?.status === 'resolved' && (this.restarted() || (!!this.ended() && dayLabel(this.ended()) !== 'Hoy')));
  protected readonly closed = computed(() => this.thread()?.status === 'resolved' && !this.fresh());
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
  private leave: (() => void) | null = null;

  constructor() {
    inject(DestroyRef).onDestroy(() => this.leave?.());
    afterNextRender(() => {
      if (this.startOpen()) void this.toggle();
    });
    // Con sesión, el nombre guardado; al cerrarla, su conversación se suelta.
    effect(() => {
      const customer = this.customer();
      untracked(() => {
        if (customer) {
          this.signedIn = true;
          if (!customer.name) void this.port.savedName().then((name) => this.savedName.set(name), () => undefined);
          if (!this.session()) void this.resume();
        } else if (this.signedIn) {
          this.signedIn = false;
          this.savedName.set('');
          this.forget();
        }
      });
    });
    effect(() => {
      // Abierta otra vez, la siguiente que se finalice vuelve a mostrarse.
      if (this.thread() && this.thread()!.status !== 'resolved') untracked(() => this.restarted.set(false));
    });
    effect(() => {
      for (const file of this.thread()?.messages.flatMap((message) => message.files ?? []) ?? []) untracked(() => void this.link(file));
    });
    effect(() => {
      const element = this.messages()?.nativeElement;
      if (this.thread() && element) queueMicrotask(() => (element.scrollTop = element.scrollHeight));
    });
    effect(() => {
      const thread = this.thread();
      if (!thread) return;
      const message = thread.messages.filter((each) => each.from === 'support').at(-1)?.id ?? 0;
      const before = this.heard;
      this.heard = { id: thread.id, message };
      if (before?.id !== thread.id || message <= before.message) return;
      untracked(() => this.announce(message));
    });
    // Con el chat abierto a la vista, lo de la tienda queda leído.
    effect(() => {
      const session = this.session();
      const latest = this.thread()?.messages.filter((message) => message.from === 'support').at(-1)?.id ?? 0;
      this.turned();
      if (!this.open() || !session || latest <= this.shown || this.document.visibilityState === 'hidden') return;
      this.shown = latest;
      void this.port.seen(session).catch(() => undefined);
    });
  }

  /** Suena con el panel cerrado o la pestaña atrás; atrás, además, el aviso del sistema. */
  private announce(message: number): void {
    const elsewhere = away(this.document);
    if (this.open() && !elsewhere) return;
    chime();
    if (elsewhere) notifyAway(this.heading(), 'Te respondieron en el chat.', `chat-${message}`, () => this.open.set(true));
  }

  protected chooseAttach(item: string, picker: HTMLInputElement): void {
    this.accept.set(item === 'pdf' ? 'application/pdf' : 'image/jpeg,image/png,image/webp');
    // El selector se abre cuando ya filtra por lo elegido.
    picker.accept = this.accept();
    picker.click();
  }

  protected attach(input: HTMLInputElement): void {
    const chosen = Array.from(input.files ?? []);
    input.value = '';
    const good = chosen.filter((file) => CHAT_FILE_TYPES.includes(file.type) && file.size <= MAX_CHAT_FILE_BYTES);
    this.files.update((files) => [...files, ...good].slice(0, 4));
    this.error.set(good.length < chosen.length ? 'Solo fotos o PDF de hasta 5 MB.' : '');
  }

  /** La cita lleva al mensaje que cita. */
  protected goTo(id: number): void {
    this.messages()?.nativeElement.querySelector(`[data-message="${id}"]`)?.scrollIntoView({ behavior: 'smooth', block: 'center' });
  }

  protected removeFile(file: File): void {
    this.files.update((files) => files.filter((other) => other !== file));
  }

  private async link(file: ChatFile): Promise<void> {
    const session = this.session();
    if (!session || this.links()[file.path]) return;
    const url = await this.port.fileUrl(session, file.path).catch(() => null);
    if (url) this.links.update((links) => ({ ...links, [file.path]: url }));
  }

  protected async toggle(): Promise<void> {
    this.open.update((open) => !open);
    if (!this.open()) return;
    // La sesión solo se lee cuando alguien abre el chat, y antes que la conversación: la de una cuenta no abre sin ella.
    await this.port.start();
    if (this.session() && !this.thread()) await this.read();
  }

  /** Enter envía; con Mayús, renglón nuevo. */
  protected onEnter(event: Event): void {
    if ((event as KeyboardEvent).shiftKey) return;
    event.preventDefault();
    void this.submit(event);
  }

  protected async submit(event: Event): Promise<void> {
    event.preventDefault();
    // Quien escribe espera respuesta: es el momento de pedir permiso para avisarle.
    askToNotify();
    if (this.busy()) return;
    if (this.closed()) {
      this.error.set('');
      this.restarted.set(true);
      return;
    }
    const session = this.session();
    const written = this.draft();
    const attached = this.files();
    const message = written.trim();
    const name = (this.accountName() || this.name()).trim().slice(0, 80);
    const email = (this.customer()?.email ?? this.email()).trim();
    if (!session && (name.length < 2 || !EMAIL.test(email))) return this.error.set('Escribe tu nombre y un correo válido.');
    if (!message && !(session && this.files().length)) return this.error.set('Escribe tu mensaje.');
    this.busy.set(true);
    this.error.set('');
    try {
      if (session) {
        const paths = await Promise.all(attached.map((file) => this.port.upload(session, file)));
        this.thread.set(await this.port.send(session, message, paths));
        this.files.update((files) => files.filter((file) => !attached.includes(file)));
      } else {
        const started = await this.port.begin(name, email, message);
        const kept = { id: started.id, token: started.token };
        this.links.set({});
        this.session.set(kept);
        this.thread.set(started);
        this.port.keep(kept);
        void this.follow(kept);
      }
      // Lo escrito mientras salía se queda.
      if (this.draft() === written) this.draft.set('');
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo enviar.');
      // Llena: la siguiente empieza de cero.
      if ((failure as { code?: string }).code === 'THREAD_FULL') this.forget();
    } finally {
      this.busy.set(false);
    }
  }

  private async read(): Promise<void> {
    const session = this.session();
    if (!session) return;
    try {
      this.thread.set(await this.port.history(session));
      void this.follow(session);
    } catch (failure) {
      // La conversación ya no existe: se empieza otra. Un fallo de red la conserva.
      if ((failure as { code?: string }).code === 'NOT_FOUND') {
        this.forget();
      } else this.error.set('No pudimos abrir tu conversación. Inténtalo de nuevo.');
    }
  }

  /** Con sesión y sin conversación en este navegador, se sigue la de la cuenta. */
  private async resume(): Promise<void> {
    const found = await this.port.mine().catch(() => null);
    if (!found || this.session()) return;
    const session = { id: found.id, token: '' };
    this.session.set(session);
    this.port.keep(session);
    if (this.open()) await this.read();
  }

  private forget(): void {
    this.leave?.();
    this.leave = null;
    this.session.set(null);
    this.thread.set(null);
    this.restarted.set(false);
    this.shown = 0;
    this.port.keep(null);
  }

  private async follow(session: ChatSession): Promise<void> {
    if (this.leave) return;
    this.leave = () => undefined;
    const leave = await this.port.watch(session.id, () => void this.refresh(session)).catch(() => null);
    // Si mientras tanto se soltó esa conversación, su canal no se queda puesto.
    if (this.session()?.id !== session.id) return leave?.();
    this.leave = leave;
  }

  private reading = false;
  private again = false;

  /** Una relectura a la vez: los avisos seguidos se juntan en la siguiente. */
  private async refresh(session: ChatSession): Promise<void> {
    if (this.reading) {
      this.again = true;
      return;
    }
    this.reading = true;
    const thread = await this.port.history(session).catch(() => null);
    this.reading = false;
    if (thread && this.session()?.id === session.id) this.thread.set(thread);
    if (this.again) {
      this.again = false;
      void this.refresh(session);
    }
  }
}
