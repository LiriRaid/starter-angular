import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, Injector, ViewEncapsulation, afterNextRender, afterRenderEffect, computed, effect, inject, input, output, signal } from '@angular/core';
import { takeUntilDestroyed, toObservable } from '@angular/core/rxjs-interop';
import { FormControl, ReactiveFormsModule } from '@angular/forms';
import { Observable, catchError, distinctUntilChanged, from, isObservable, map, of, startWith, switchMap, tap, timer } from 'rxjs';

import { SaButton } from '../sa-button/sa-button';
import { SaIcon } from '../sa-icon/sa-icon';
import { SaInput } from '../sa-input/sa-input';

export type SaSearchMode = 'input' | 'collapsed' | 'chat';

/** Un resultado del popover: lo que se muestra y lo que el padre necesita para abrirlo. */
export interface SaSearchResult {
  readonly id: string;
  readonly title: string;
  /** Segunda línea, más tenue: la carpeta, la categoría, el SKU… */
  readonly subtitle?: string;
  readonly icon?: string;
  readonly link?: string;
}

/** De dónde salen los resultados: una lista ya filtrada para el término, en el acto, con una promesa o con un observable. */
export type SaSearchSource = (term: string) => readonly SaSearchResult[] | Promise<readonly SaSearchResult[]> | Observable<readonly SaSearchResult[]>;

let nextSearchId = 0;

@Component({
  selector: 'sa-search',
  standalone: true,
  imports: [ReactiveFormsModule, SaButton, SaIcon, SaInput],
  templateUrl: './sa-search.html',
  styleUrl: './sa-search.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: {
    '[class.sa-search--input]': 'mode() !== "collapsed" && !renderCollapsed()',
    '[class.sa-search--collapsed]': 'renderCollapsed()',
    '[class.sa-search--chat]': 'mode() === "chat" && !renderCollapsed()',
    '(focusin)': 'panelOpen.set(true)',
    '(focusout)': 'onFocusOut($event)',
    '(keydown)': 'onKeydown($event)',
  },
})
export class SaSearch {
  private readonly collapseTransitionMs = 400;

  readonly mode = input<SaSearchMode>('input');
  readonly control = input.required<FormControl<string | null>>();
  readonly placeholder = input<string>('Buscar...');
  readonly inputClass = input<string>('');

  /** Con una fuente, al escribir se abre debajo un popover con lo que devuelve; sin ella, el buscador solo emite el término. */
  readonly source = input<SaSearchSource | null>(null);
  readonly maxResults = input(8);
  /** Espera tras la última tecla antes de consultar la fuente, para no pedir una búsqueda por letra. */
  readonly debounceMs = input(150);
  readonly resultsLabel = input('Resultados de la búsqueda');

  readonly searchEnter = output<string>();
  readonly collapsedSearchClick = output<void>();
  readonly backClick = output<void>();
  /** El resultado elegido con clic o con Enter; el campo se vacía y el popover se cierra. */
  readonly resultSelect = output<SaSearchResult>();

  readonly renderCollapsed = signal(false);

  readonly panelOpen = signal(false);
  readonly results = signal<readonly SaSearchResult[]>([]);
  readonly loading = signal(false);
  readonly activeIndex = signal(0);
  private readonly term = signal('');

  readonly showPanel = computed(() => !!this.source() && this.panelOpen() && this.term().length > 0 && !this.renderCollapsed());

  protected readonly listboxId = `sa-search-${nextSearchId++}-listbox`;

  private collapseTimer: ReturnType<typeof setTimeout> | null = null;
  private focusOnExpand = false;
  private focusTimer: ReturnType<typeof setTimeout> | null = null;
  private readonly focusRequestMs = 1500;
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly injector = inject(Injector);

  constructor() {
    let initialized = false;

    effect(() => {
      const current = this.mode();
      if (!initialized) {
        this.renderCollapsed.set(current === 'collapsed');
        initialized = true;
        return;
      }
      this.clearTimer();
      if (current === 'collapsed') {
        this.collapseTimer = setTimeout(() => {
          this.renderCollapsed.set(true);
          this.collapseTimer = null;
        }, this.collapseTransitionMs);
      } else {
        requestAnimationFrame(() => {
          this.renderCollapsed.set(false);
          this.focusFieldAfterRender();
        });
      }
    });

    this.watchTerm();
    afterRenderEffect(() => this.syncComboboxAttributes());

    inject(DestroyRef).onDestroy(() => {
      this.clearTimer();
      this.clearFocusTimer();
    });
  }

  optionId(index: number): string {
    return `${this.listboxId}-${index}`;
  }

  /**
   * El padre decide el modo (el sidebar, la lista de conversaciones): el botón avisa y, cuando el padre lo expande,
   * el cursor queda en el campo sin que el padre tenga que buscarlo. Un cambio de modo que no viene del botón no roba el foco.
   */
  onCollapsedClick(): void {
    this.focusOnExpand = true;
    // Si el padre no expande el buscador, la petición caduca: un cambio de modo posterior no roba el foco.
    if (this.focusTimer) clearTimeout(this.focusTimer);
    this.focusTimer = setTimeout(() => {
      this.focusOnExpand = false;
      this.focusTimer = null;
    }, this.focusRequestMs);
    this.collapsedSearchClick.emit();
  }

  onKeyup(event: KeyboardEvent): void {
    const term = this.control().value?.trim() || '';

    if (event.key === 'Enter' || term === '') {
      this.searchEnter.emit(term);
    }
  }

  /** Flechas, Enter y Escape del combobox: solo actúan mientras el popover está abierto. */
  onKeydown(event: KeyboardEvent): void {
    if (!this.showPanel()) return;
    const count = this.results().length;

    switch (event.key) {
      case 'ArrowDown':
        event.preventDefault();
        if (count) this.activeIndex.update((index) => (index + 1) % count);
        break;
      case 'ArrowUp':
        event.preventDefault();
        if (count) this.activeIndex.update((index) => (index - 1 + count) % count);
        break;
      case 'Enter': {
        // Mientras la fuente responde, la lista todavía es la del término anterior: Enter no elige nada.
        const result = this.loading() ? undefined : this.results()[this.activeIndex()];
        if (result) {
          event.preventDefault();
          this.select(result);
        }
        break;
      }
      case 'Escape':
        event.preventDefault();
        this.control().setValue('');
        this.panelOpen.set(false);
        break;
    }
  }

  onFocusOut(event: FocusEvent): void {
    if (!this.host.nativeElement.contains(event.relatedTarget as Node | null)) this.panelOpen.set(false);
  }

  select(result: SaSearchResult): void {
    this.resultSelect.emit(result);
    this.control().setValue('');
    this.panelOpen.set(false);
  }

  /** El término de cada tecla, sin espacios en los bordes, pide a la fuente sus resultados; un término nuevo cancela la consulta anterior. */
  private watchTerm(): void {
    toObservable(this.control)
      .pipe(
        switchMap((control) => control.valueChanges.pipe(startWith(control.value))),
        map((value) => (value ?? '').trim()),
        distinctUntilChanged(),
        tap((term) => {
          this.term.set(term);
          this.activeIndex.set(0);
          // Escribir con el foco dentro vuelve a abrir el popover que Escape cerró.
          if (term && this.host.nativeElement.contains(this.host.nativeElement.ownerDocument.activeElement)) this.panelOpen.set(true);
        }),
        switchMap((term) => {
          const source = this.source();
          if (!term || !source) {
            this.loading.set(false);
            return of<readonly SaSearchResult[]>([]);
          }
          this.loading.set(true);
          return timer(this.debounceMs()).pipe(
            switchMap(() => toResults(source(term))),
            catchError(() => of<readonly SaSearchResult[]>([])),
          );
        }),
        takeUntilDestroyed(),
      )
      .subscribe((results) => {
        this.results.set(results.slice(0, this.maxResults()));
        this.activeIndex.set(0);
        this.loading.set(false);
      });
  }

  /** El campo es un combobox que controla el listbox del popover (APG, "combobox with listbox popup"). */
  private syncComboboxAttributes(): void {
    const field = this.field();
    if (!field) return;

    if (!this.source()) {
      for (const name of ['role', 'aria-autocomplete', 'aria-expanded', 'aria-controls', 'aria-activedescendant']) field.removeAttribute(name);
      return;
    }

    const listed = this.showPanel() && this.results().length > 0;
    field.setAttribute('role', 'combobox');
    field.setAttribute('aria-autocomplete', 'list');
    field.setAttribute('aria-expanded', String(this.showPanel()));
    setOrRemove(field, 'aria-controls', listed ? this.listboxId : null);
    setOrRemove(field, 'aria-activedescendant', listed ? this.optionId(this.activeIndex()) : null);
  }

  private field(): HTMLInputElement | null {
    return this.host.nativeElement.querySelector<HTMLInputElement>('input');
  }

  private focusFieldAfterRender(): void {
    if (!this.focusOnExpand) return;
    this.focusOnExpand = false;

    // Sin scroll: mientras el padre todavía se ensancha, el campo no cabe y el navegador correría el contenedor para mostrarlo.
    afterNextRender(() => this.field()?.focus({ preventScroll: true }), { injector: this.injector });
  }

  private clearFocusTimer(): void {
    if (!this.focusTimer) return;
    clearTimeout(this.focusTimer);
    this.focusTimer = null;
  }

  private clearTimer(): void {
    if (!this.collapseTimer) return;
    clearTimeout(this.collapseTimer);
    this.collapseTimer = null;
  }
}

function toResults(value: ReturnType<SaSearchSource>): Observable<readonly SaSearchResult[]> {
  if (isObservable(value)) return value;
  if (value instanceof Promise) return from(value);
  return of(value);
}

function setOrRemove(element: HTMLElement, name: string, value: string | null): void {
  if (value === null) element.removeAttribute(name);
  else element.setAttribute(name, value);
}
