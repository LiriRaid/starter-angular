import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, ViewEncapsulation, afterNextRender, computed, effect, inject, input, linkedSignal, output, signal, untracked, viewChild } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { FormControl, FormsModule } from '@angular/forms';
import { Editor } from '@tiptap/core';
import Mention from '@tiptap/extension-mention';
import { Placeholder } from '@tiptap/extensions';
import StarterKit from '@tiptap/starter-kit';

import { accentFor } from '@shared/utils/avatar-accent';
import { deriveInitials } from '@shared/utils/derive-initials';
import { SA_COMPOSER_SOURCE, type SaComposerMember as TeamMember, type SaComposerSavedReply as SavedReply } from './sa-composer.source';
import { SaAvatar } from '../sa-avatar/sa-avatar';
import { SaButton } from '../sa-button/sa-button';
import { SaIcon } from '../sa-icon/sa-icon';
import { SaInput } from '../sa-input/sa-input';
import { SaModal } from '../sa-modal/sa-modal';
import { SaPopover, type SaPopoverActionItem } from '../sa-popover/sa-popover';
import { SaSearch } from '../sa-search/sa-search';
import { SaTextarea } from '../sa-textarea/sa-textarea';
import { SaTooltip } from '../sa-tooltip/sa-tooltip.directive';

export interface ComposedMessage {
  /** HTML corto del editor; vacío si solo van archivos. */
  readonly body: string;
  /** Lo mismo en texto plano. */
  readonly text: string;
  readonly kind: 'support' | 'note';
  readonly files: readonly File[];
  /** El mensaje al que responde. */
  readonly replyTo?: number;
  /** A quiénes del equipo nombra una nota. */
  readonly mentions: readonly string[];
  /** Solo en modo correo. */
  readonly subject: string;
}

export interface QuotedMessage {
  readonly id: number;
  readonly author: string;
  readonly preview: string;
  readonly note: boolean;
}

const EMOJIS = ['😊', '😄', '😉', '😍', '🥰', '🙌', '👍', '👏', '🙏', '💛', '✨', '🎉', '💬', '📝', '🛍️', '📦', '🚚', '✅', '⏰', '💳', '📸', '👀', '🤝', '❤️'];
const IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/webp'];
const FILE_TYPES = [...IMAGE_TYPES, 'application/pdf'];
const MAX_FILE_BYTES = 5 * 1024 * 1024;
const MAX_FILES = 4;

const TOOLS = [
  { mark: 'bold', icon: 'Bold', label: 'Negrita (Ctrl+B)' },
  { mark: 'italic', icon: 'Italic', label: 'Cursiva (Ctrl+I)' },
  { mark: 'bulletList', icon: 'List', label: 'Lista con viñetas (Ctrl+Shift+8)' },
  { mark: 'orderedList', icon: 'ListOrdered', label: 'Lista numerada (Ctrl+Shift+7)' },
  { mark: 'blockquote', icon: 'Quote', label: 'Cita' },
  { mark: 'link', icon: 'Link', label: 'Enlace' },
] as const;
type Mark = (typeof TOOLS)[number]['mark'];

const PRESENCE: Readonly<Record<string, string>> = { online: 'En línea', away: 'Ausente', busy: 'Ocupado', invisible: 'Desconectado' };

const ATTACH_ITEMS: readonly SaPopoverActionItem[] = [
  { id: 'document', label: 'Documento PDF', icon: 'FileText' },
  { id: 'gallery', label: 'Galería', icon: 'Images' },
];

const escape = (text: string): string => text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
/** Dónde está el cursor en la pantalla. */
function caretRect(): DOMRect | null {
  const selection = window.getSelection();
  if (!selection?.rangeCount) return null;
  const range = selection.getRangeAt(0).cloneRange();
  range.collapse(true);
  return range.getClientRects?.()[0] ?? null;
}
/** El texto de una respuesta guardada, por párrafos. */
const paragraphs = (text: string): string => text.split('\n').map((line) => `<p>${escape(line)}</p>`).join('');
/** El HTML guardado, como texto para editarlo. */
const plain = (html: string): string => {
  const holder = new DOMParser().parseFromString(html.replace(/<\/(p|li|blockquote)>/g, '\n').replace(/<br[^>]*>/g, '\n'), 'text/html');
  return (holder.body.textContent ?? '').replace(/\n{2,}/g, '\n').trim();
};

/**
 * Donde se escribe: la respuesta de un chat o de un correo, o una nota que solo ve el equipo; con formato, menciones,
 * respuestas guardadas, emojis y adjuntos. En modo correo lleva además «Para» y «Asunto».
 */
@Component({
  selector: 'sa-composer',
  imports: [FormsModule, SaAvatar, SaButton, SaIcon, SaInput, SaModal, SaPopover, SaSearch, SaTextarea, SaTooltip],
  templateUrl: './sa-composer.html',
  styleUrls: ['./sa-composer.css', './sa-composer-panels.css'],
  // El contenido del editor lo crea TipTap y los paneles salen fuera: los estilos tienen que alcanzarlos.
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaComposer {
  private readonly source = inject(SA_COMPOSER_SOURCE, { optional: true });
  private readonly host = viewChild.required<ElementRef<HTMLElement>>('editor');
  private readonly emojiPopover = viewChild<SaPopover>('emojiPopover');
  private readonly mentionPopover = viewChild<SaPopover>('mentionPopover');
  private readonly mentionAnchor = viewChild<ElementRef<HTMLElement>>('mentionAnchor');

  readonly mode = input<'chat' | 'email'>('chat');
  readonly busy = input(false);
  /** Correo automático: no se le contesta; queda la nota para el equipo. */
  readonly noReply = input(false);
  readonly replyTo = input<QuotedMessage | null>(null);
  /** A quién sale el correo. */
  readonly to = input('');
  /** El asunto que se propone; se puede cambiar. */
  readonly suggestedSubject = input('');
  /** Para completar «{{cliente}}» en una respuesta guardada. */
  readonly contactName = input('');
  /** Para completar «{{marca}}» en una respuesta guardada: el nombre del negocio. */
  readonly brand = input('');
  readonly send = output<ComposedMessage>();
  readonly cancelReply = output();

  protected readonly tools = TOOLS;
  protected readonly emojis = EMOJIS;
  protected readonly attachItems = ATTACH_ITEMS;
  protected readonly initials = deriveInitials;
  protected readonly color = accentFor;
  protected readonly presence = PRESENCE;
  protected readonly kind = linkedSignal<'support' | 'note'>(() => (this.noReply() ? 'note' : 'support'));
  protected readonly subject = linkedSignal(() => this.suggestedSubject());
  protected readonly files = signal<readonly File[]>([]);
  protected readonly accept = signal(FILE_TYPES.join(','));
  protected readonly problem = signal('');
  private readonly written = signal(false);
  protected readonly active = signal<Readonly<Partial<Record<Mark, boolean>>>>({});
  protected readonly empty = computed(() => !this.written() && this.files().length === 0);

  private readonly team = signal<readonly TeamMember[]>([]);
  protected readonly people = signal<readonly TeamMember[]>([]);
  protected readonly chosen = signal(0);
  private pick: ((attrs: { id: string; label: string }) => void) | null = null;

  protected readonly linking = signal(false);
  protected readonly linkText = signal('');
  protected readonly linkUrl = signal('');

  protected readonly repliesOpen = signal(false);
  protected readonly replies = signal<readonly SavedReply[] | null>(null);
  protected readonly replySearch = new FormControl('', { nonNullable: true });
  private readonly replyTerm = toSignal(this.replySearch.valueChanges, { initialValue: '' });
  protected readonly found = computed(() => {
    const term = this.replyTerm().trim().toLowerCase();
    return (this.replies() ?? []).filter((reply) => !term || reply.title.toLowerCase().includes(term) || plain(reply.body).toLowerCase().includes(term));
  });
  protected readonly editing = signal<SavedReply | 'new' | null>(null);
  protected readonly draftTitle = signal('');
  protected readonly draftBody = signal('');
  protected readonly preview = plain;

  protected readonly sendLabel = computed(() => (this.kind() === 'note' ? 'Guardar nota' : this.mode() === 'email' ? 'Enviar correo' : 'Enviar'));

  editor: Editor | null = null;
  private lastSent: { readonly html: string; readonly files: readonly File[] } | null = null;

  constructor() {
    afterNextRender(() => {
      this.editor = new Editor({
        element: this.host().nativeElement,
        extensions: [
          StarterKit.configure({ heading: false, codeBlock: false, code: false, strike: false, horizontalRule: false, underline: false, link: { openOnClick: false, defaultProtocol: 'https' } }),
          Placeholder.configure({ placeholder: () => this.placeholder() }),
          Mention.configure({
            HTMLAttributes: { class: 'sa-mention' },
            suggestion: {
              char: '@',
              allow: () => this.kind() === 'note',
              items: ({ query }) => this.team().filter((person) => person.name.toLowerCase().includes(query.toLowerCase())),
              render: () => ({
                onStart: (props) => {
                  this.showPeople(props.items as TeamMember[], props.command, props.clientRect?.());
                  // Quién está se vuelve a preguntar cada vez que se abre la lista.
                  void this.loadTeam();
                },
                onUpdate: (props) => this.showPeople(props.items as TeamMember[], props.command, props.clientRect?.()),
                onKeyDown: ({ event }) => this.peopleKey(event),
                onExit: () => this.hidePeople(),
              }),
            },
          }),
        ],
        editorProps: {
          attributes: { 'aria-label': 'Mensaje', role: 'textbox', 'aria-multiline': 'true' },
          handleKeyDown: (_view, event) => {
            if (event.key !== 'Enter' || !(event.ctrlKey || event.metaKey)) return false;
            this.submit();
            return true;
          },
        },
        onTransaction: () => this.sync(),
      });
      void this.loadTeam();
    });
    // Citar una nota solo se puede con otra nota.
    effect(() => {
      const quoted = this.replyTo();
      if (quoted?.note) untracked(() => this.chooseKind('note'));
      else if (quoted) untracked(() => this.editor?.commands.focus());
    });
    // El texto de ayuda depende de la pestaña, y esta también cambia sola al pasar de un correo a otro.
    effect(() => {
      this.kind();
      untracked(() => this.editor?.view.dispatch(this.editor.state.tr));
    });
    inject(DestroyRef).onDestroy(() => this.editor?.destroy());
  }

  /** Deja el composer vacío, listo para lo siguiente. */
  reset(): void {
    // La pestaña primero: al vaciar se vuelve a leer el texto de ayuda.
    this.kind.set(this.noReply() ? 'note' : 'support');
    this.editor?.commands.clearContent(true);
    this.files.set([]);
    this.problem.set('');
  }

  /** Lo enviado llegó: se quita, sin tocar lo que se haya escrito o adjuntado mientras salía. */
  sent(): void {
    const sent = this.lastSent;
    this.lastSent = null;
    if (!sent) return;
    this.files.update((files) => files.filter((file) => !sent.files.includes(file)));
    if (this.editor?.getHTML() !== sent.html) return;
    this.kind.set(this.noReply() ? 'note' : 'support');
    this.editor.commands.clearContent(true);
    this.problem.set('');
  }

  private placeholder(): string {
    if (this.kind() === 'note') return 'Escribe una nota para tu equipo — usa @ para mencionar…';
    return this.mode() === 'email' ? 'Escribe la respuesta del correo…' : 'Responder por Chat web…';
  }

  protected chooseKind(kind: 'support' | 'note'): void {
    this.kind.set(kind);
    // El texto de ayuda se vuelve a leer.
    this.editor?.view.dispatch(this.editor.state.tr);
    this.editor?.commands.focus();
  }

  protected format(mark: Mark): void {
    const chain = this.editor?.chain().focus();
    if (!chain) return;
    if (mark === 'bold') chain.toggleBold().run();
    else if (mark === 'italic') chain.toggleItalic().run();
    else if (mark === 'bulletList') chain.toggleBulletList().run();
    else if (mark === 'orderedList') chain.toggleOrderedList().run();
    else if (mark === 'blockquote') chain.toggleBlockquote().run();
    else if (this.editor!.isActive('link')) chain.unsetLink().run();
    else this.openLink();
  }

  private openLink(): void {
    const { from, to } = this.editor!.state.selection;
    this.linkText.set(this.editor!.state.doc.textBetween(from, to, ' '));
    this.linkUrl.set('');
    this.linking.set(true);
  }

  protected applyLink(): void {
    const written = this.linkUrl().trim();
    if (!written || !this.editor) return;
    const href = /^(https?:|mailto:)/i.test(written) ? written : `https://${written}`;
    const text = this.linkText().trim() || written;
    this.editor.chain().focus().insertContent({ type: 'text', text, marks: [{ type: 'link', attrs: { href } }] }).run();
    this.linking.set(false);
  }

  /** El botón «Mencionar» escribe la «@» y deja la lista abierta. */
  protected startMention(): void {
    const editor = this.editor;
    if (!editor) return;
    const before = editor.state.doc.textBetween(Math.max(0, editor.state.selection.from - 1), editor.state.selection.from, ' ');
    editor.chain().focus().insertContent(before && !/\s/.test(before) ? ' @' : '@').run();
  }

  private async loadTeam(): Promise<void> {
    const team = await this.source?.team().catch(() => null);
    if (!team) return;
    this.team.set(team);
    // Con la lista abierta, se refresca la presencia sin cambiar a quiénes muestra.
    this.people.update((shown) => shown.map((person) => team.find((other) => other.id === person.id) ?? person));
  }

  private showPeople(people: TeamMember[], command: (attrs: { id: string; label: string }) => void, fallback: DOMRect | null | undefined): void {
    this.pick = command;
    this.people.set(people);
    this.chosen.set(0);
    // Dos cuadros: el navegador puede desplazar hasta el cursor y la lista tiene que estar dibujada para medirse;
    // sin eso se abría lejos de la «@».
    requestAnimationFrame(() => requestAnimationFrame(() => {
      const anchor = this.mentionAnchor()?.nativeElement;
      const caret = caretRect() ?? fallback;
      if (!anchor || !caret || !this.pick) return;
      // Lo fijo se mide desde la ventana, salvo dentro de una caja con `container-type`: ahí su origen es la caja.
      anchor.style.left = '0px';
      anchor.style.top = '0px';
      const origin = anchor.getBoundingClientRect();
      anchor.style.left = `${caret.left - origin.left}px`;
      anchor.style.top = `${caret.top - origin.top}px`;
      anchor.style.height = `${Math.max(caret.height, 20)}px`;
      this.mentionPopover()?.hide();
      this.mentionPopover()?.show({ currentTarget: anchor, target: anchor } as unknown as MouseEvent);
    }));
  }

  private hidePeople(): void {
    this.pick = null;
    this.people.set([]);
    this.mentionPopover()?.hide();
  }

  private peopleKey(event: KeyboardEvent): boolean {
    const total = this.people().length;
    if (!total) return false;
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      this.chosen.update((index) => (index + (event.key === 'ArrowDown' ? 1 : -1) + total) % total);
      return true;
    }
    if (event.key === 'Escape') {
      this.hidePeople();
      return true;
    }
    if (event.key !== 'Enter' || event.ctrlKey || event.metaKey) return false;
    this.mention(this.people()[this.chosen()]!);
    return true;
  }

  protected mention(person: TeamMember): void {
    this.pick?.({ id: person.id, label: person.name });
    this.hidePeople();
  }

  protected addEmoji(emoji: string): void {
    this.editor?.chain().focus().insertContent(emoji).run();
    this.emojiPopover()?.hide();
  }

  protected chooseAttach(item: string, picker: HTMLInputElement): void {
    this.accept.set(item === 'document' ? 'application/pdf' : IMAGE_TYPES.join(','));
    // El selector se abre cuando ya filtra por lo elegido.
    picker.accept = this.accept();
    picker.click();
  }

  protected attach(input: HTMLInputElement): void {
    const picked = Array.from(input.files ?? []);
    input.value = '';
    const good = picked.filter((file) => FILE_TYPES.includes(file.type) && file.size <= MAX_FILE_BYTES);
    const next = [...this.files(), ...good];
    this.problem.set(good.length < picked.length ? 'Solo fotos o PDF de hasta 5 MB.' : next.length > MAX_FILES ? `Hasta ${MAX_FILES} archivos por mensaje.` : '');
    this.files.set(next.slice(0, MAX_FILES));
  }

  protected remove(file: File): void {
    this.files.update((files) => files.filter((other) => other !== file));
  }

  protected size(bytes: number): string {
    return bytes < 1024 * 1024 ? `${Math.max(1, Math.round(bytes / 1024))} KB` : `${(bytes / 1024 / 1024).toFixed(1)} MB`;
  }

  protected openReplies(): void {
    this.replySearch.setValue('');
    this.editing.set(null);
    this.repliesOpen.set(true);
    const source = this.source;
    if (source) void this.changeReplies(() => source.replies());
  }

  protected useReply(reply: SavedReply): void {
    const body = reply.body.replaceAll('{{cliente}}', escape(this.contactName().split(' ')[0] || 'cliente')).replaceAll('{{marca}}', escape(this.brand()));
    this.repliesOpen.set(false);
    this.editor?.chain().focus().insertContent(body).run();
  }

  protected editReply(reply: SavedReply | 'new'): void {
    this.editing.set(reply);
    this.draftTitle.set(reply === 'new' ? '' : reply.title);
    this.draftBody.set(reply === 'new' ? (this.written() ? plain(this.editor!.getHTML()) : '') : plain(reply.body));
  }

  protected insertVariable(name: 'cliente' | 'marca'): void {
    this.draftBody.update((body) => `${body}${body && !/\s$/.test(body) ? ' ' : ''}{{${name}}}`);
  }

  protected async keepReply(): Promise<void> {
    const editing = this.editing();
    const title = this.draftTitle().trim();
    const body = this.draftBody().trim();
    if (!editing || !title || !body) return;
    const source = this.source;
    if (source && (await this.changeReplies(() => source.saveReply(editing === 'new' ? null : editing.id, title, paragraphs(body))))) this.editing.set(null);
  }

  protected async forgetReply(reply: SavedReply): Promise<void> {
    const source = this.source;
    if (source) await this.changeReplies(() => source.deleteReply(reply.id));
  }

  protected submit(): void {
    const note = this.kind() === 'note';
    if (this.busy() || this.empty()) return;
    if (!note && this.mode() === 'email' && (!this.subject().trim() || !this.written())) return this.problem.set('Escribe el asunto y el mensaje.');
    this.lastSent = { html: this.editor!.getHTML(), files: this.files() };
    const mentions = new Set<string>();
    this.editor!.state.doc.descendants((node) => {
      if (node.type.name === 'mention' && node.attrs['id']) mentions.add(node.attrs['id'] as string);
    });
    this.send.emit({
      body: this.written() ? this.editor!.getHTML() : '',
      text: this.editor!.getText().trim(),
      kind: this.kind(),
      files: this.files(),
      replyTo: this.replyTo()?.id,
      mentions: note ? [...mentions] : [],
      subject: this.subject().trim(),
    });
  }

  private sync(): void {
    const editor = this.editor;
    if (!editor) return;
    this.written.set(editor.getText().trim().length > 0);
    this.active.set(Object.fromEntries(TOOLS.map(({ mark }) => [mark, editor.isActive(mark)])));
  }

  private async changeReplies(action: () => Promise<readonly SavedReply[]>): Promise<boolean> {
    this.problem.set('');
    try {
      this.replies.set(await action());
      return true;
    } catch (failure) {
      this.problem.set(failure instanceof Error ? failure.message : 'No se pudo completar.');
      return false;
    }
  }
}
