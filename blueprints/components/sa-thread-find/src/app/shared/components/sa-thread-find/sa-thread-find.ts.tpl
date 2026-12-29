import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, afterNextRender, afterRenderEffect, computed, effect, inject, input, linkedSignal, output, untracked } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { FormControl } from '@angular/forms';

import { SaButton } from '../sa-button/sa-button';
import { SaSearch } from '../sa-search/sa-search';

export interface ThreadText {
  readonly id: number;
  /** Como se lee en pantalla, sin etiquetas. */
  readonly text: string;
}

/** El nombre del resaltado; su estilo está en los estilos globales (`::highlight`). */
const HIGHLIGHT = 'thread-find';

/** Sin tildes ni mayúsculas, y con los espacios como uno solo. */
const plain = (text: string): string => text.normalize('NFD').replace(/\p{Diacritic}/gu, '').replace(/\s+/g, ' ').toLowerCase().trim();

/** El texto que se ve de un cuerpo con formato; los bloques y saltos separan palabras. */
export const shownText = (html: string): string => new DOMParser().parseFromString(html.replace(/<\/(p|li|div|blockquote)>|<br\s*\/?>/g, '$& '), 'text/html').body.textContent ?? '';

/** Dónde está lo buscado bajo `root`, letra por letra sin tildes ni mayúsculas. */
function rangesIn(root: Node, wanted: string): Range[] {
  const page = root.ownerDocument!;
  const ranges: Range[] = [];
  const walker = page.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  for (let node = walker.nextNode() as Text | null; node; node = walker.nextNode() as Text | null) {
    if (node.parentElement?.closest('style')) continue;
    // Se recuerda de qué letra del original salió cada una.
    let folded = '';
    const from: number[] = [];
    for (let at = 0; at < node.data.length; at++) {
      for (const letter of node.data[at]!.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase()) {
        folded += letter;
        from.push(at);
      }
    }
    for (let start = folded.indexOf(wanted); start >= 0; start = folded.indexOf(wanted, start + wanted.length)) {
      const range = page.createRange();
      range.setStart(node, from[start]!);
      range.setEnd(node, from[start + wanted.length - 1]! + 1);
      ranges.push(range);
    }
  }
  return ranges;
}

/** Dónde está lo buscado dentro de los mensajes, también en el marco de los que traen diseño, para subrayarlo sin tocarlo. */
export function matchRanges(list: HTMLElement, term: string): Range[] {
  const wanted = plain(term);
  if (!wanted) return [];
  return Array.from(list.querySelectorAll('[data-message]')).flatMap((message) => [
    ...rangesIn(message, wanted),
    ...Array.from(message.querySelectorAll('iframe'), (frame) => (frame.contentDocument?.body ? rangesIn(frame.contentDocument.body, wanted) : [])).flat(),
  ]);
}

/** Subraya en una página (la del panel o la de un marco) los tramos que son suyos; sin tramos, quita los que hubiera. */
function paint(page: Document, ranges: readonly Range[]): void {
  const view = page.defaultView as (Window & typeof globalThis) | null;
  const registry = view?.CSS?.highlights;
  if (!view || !registry || typeof view.Highlight === 'undefined') return;
  registry.set(HIGHLIGHT, new view.Highlight(...ranges.filter((range) => range.startContainer.ownerDocument === page)));
}

/** Buscar dentro de una conversación abierta: ocupa su encabezado, cuenta las coincidencias y salta de una a otra. */
@Component({
  selector: 'sa-thread-find',
  imports: [SaButton, SaSearch],
  template: `
    <sa-search class="min-w-0 flex-1 w-full" mode="chat" [control]="control" placeholder="Buscar en la conversación..." (backClick)="closed.emit()" (searchEnter)="$event && step(-1)" />
    @if (term().trim()) {
      <span class="whitespace-nowrap text-caption-2-regular text-(--app-text-muted)" role="status">{{ matches().length ? index() + 1 + ' de ' + matches().length : 'Sin resultados' }}</span>
    }
    <sa-button variant="text" size="small" rounded="full" icon="ChevronUp" ariaLabel="Coincidencia anterior" [disabled]="matches().length < 2" (onClick)="step(-1)" />
    <sa-button variant="text" size="small" rounded="full" icon="ChevronDown" ariaLabel="Coincidencia siguiente" [disabled]="matches().length < 2" (onClick)="step(1)" />
  `,
  host: { class: 'flex min-w-0 flex-1 items-center gap-1', '(keydown.escape)': 'closed.emit()' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaThreadFind {
  readonly messages = input.required<readonly ThreadText[]>();
  /** La lista pintada, donde se subraya lo encontrado. */
  readonly within = input<HTMLElement | undefined>(undefined);
  /** Enfoca el campo al aparecer: se abre para escribir. Apágalo donde solo se muestra. */
  readonly focusOnOpen = input(true);
  /** El mensaje de la coincidencia a la vista; `null` si no hay. */
  readonly found = output<number | null>();
  readonly closed = output<void>();

  protected readonly control = new FormControl('', { nonNullable: true });
  protected readonly term = toSignal(this.control.valueChanges, { initialValue: '' });
  protected readonly matches = computed(
    () => {
      const wanted = plain(this.term());
      return wanted ? this.messages().filter((message) => plain(message.text).includes(wanted)).map((message) => message.id) : [];
    },
    // Si llega un mensaje y no cambia lo encontrado, se sigue en la misma coincidencia.
    { equal: (before, after) => before.length === after.length && before.every((id, at) => id === after[at]) },
  );
  /** Se empieza por la más reciente. */
  protected readonly index = linkedSignal(() => this.matches().length - 1);

  constructor() {
    const host = inject<ElementRef<HTMLElement>>(ElementRef);
    afterNextRender(() => this.focusOnOpen() && host.nativeElement.querySelector('input')?.focus());
    effect(() => {
      const id = this.matches()[this.index()] ?? null;
      untracked(() => this.found.emit(id));
    });
    // Después de pintar: un mensaje que llega también se subraya.
    afterRenderEffect(() => {
      const list = this.within();
      const term = this.term();
      this.messages();
      if (!list) return;
      const ranges = matchRanges(list, term);
      for (const page of [list.ownerDocument, ...Array.from(list.querySelectorAll('iframe'), (frame) => frame.contentDocument)]) if (page) paint(page, ranges);
    });
    inject(DestroyRef).onDestroy(() => {
      const list = this.within();
      for (const page of [list?.ownerDocument, ...Array.from(list?.querySelectorAll('iframe') ?? [], (frame) => frame.contentDocument)]) if (page) paint(page, []);
    });
  }

  protected step(direction: 1 | -1): void {
    const total = this.matches().length;
    if (total) this.index.update((at) => (at + direction + total) % total);
  }
}
