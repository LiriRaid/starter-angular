import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, Injector, PLATFORM_ID, Renderer2, ViewEncapsulation, afterNextRender, booleanAttribute, effect, inject, input, untracked } from '@angular/core';
import { isPlatformServer } from '@angular/common';

import { isFiller } from '@shared/utils/skeleton-rows';

const REVEAL_MS = 350;
const REVEAL_STEP_MS = 10;
const REVEAL_MAX_STEPS = 10;
/** Lo que empieza un poco arriba de la pantalla todavía puede asomar. */
const OFFSCREEN_MARGIN_PX = 200;
const BOLD_WEIGHT = 600;
const BOLD_WIDER = 1.05;
/** Una pieza de texto que carga: su barra mide lo que ocupa su texto. Lo marcado como recuadro usa su caja, y lo que trae `--sk-w` ya dijo su largo. */
const TEXT_PIECES = '[data-sk-dynamic]:not([data-sk-box], [data-sk-round])';

type Line = { top: number; left: number; width: number; height: number };

/** Los renglones de un texto: dónde empieza cada uno dentro de `box` y cuánto mide, en px. */
function textLines(el: HTMLElement, box: DOMRect): Line[] {
  const range = document.createRange();
  range.selectNodeContents(el);
  const lines: { top: number; left: number; right: number; height: number }[] = [];
  for (const { top, left, right, width, height } of Array.from(range.getClientRects?.() ?? [])) {
    if (width === 0) continue;
    const line = lines.find((other) => Math.abs(other.top - top) < height / 2);
    if (!line) lines.push({ top, left, right, height });
    else Object.assign(line, { left: Math.min(left, line.left), right: Math.max(right, line.right) });
  }
  return lines.filter((line) => line.top < box.bottom - 1).map(({ top, left, right, height }) => ({ top: top - box.top, left: left - box.left, width: Math.min(right, box.right) - left, height }));
}

/** Hasta dónde puede llegar la barra de un texto sin salirse de la caja que lo contiene, en px. */
function roomFor(el: HTMLElement, box: DOMRect): number {
  const parent = el.parentElement;
  if (!parent) return Infinity;
  return parent.getBoundingClientRect().right - (parseFloat(getComputedStyle(parent).paddingRight) || 0) - box.left;
}

/** Una máscara con un recuadro redondeado por renglón: la barra de un texto largo se ve como sus renglones. */
function linesMask(lines: readonly Line[], box: DOMRect, em: number): string {
  const bars = lines.map(({ top, left, width, height }) => `<rect x='${left.toFixed(1)}' y='${(top + (height - em) / 2).toFixed(1)}' width='${width.toFixed(1)}' height='${em}' rx='6'/>`).join('');
  return `url("data:image/svg+xml,${encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='${box.width}' height='${box.height}'>${bars}</svg>`)}")`;
}

/**
 * El skeleton de una región, sobre su diseño real: no mide ni guarda nada. Mientras carga, lo que no cambia (títulos,
 * encabezados, botones) se ve tal cual y cada pieza marcada `data-sk-dynamic` es una barra del largo de su texto; las filas
 * que se repiten (`data-sk-row`) las pone quien la usa, con relleno (`SkeletonRowsService`). `data-sk-box` es un recuadro
 * de toda la caja (`data-sk-round`, redondo; `data-sk-box="pill"`, un chip), `data-sk-lines` un texto de varios renglones y
 * `--sk-w` el largo en em de una pieza vacía. Al llegar los datos las barras se retiran de arriba hacia abajo.
 */
@Component({
  // Va sobre el contenedor de lo que carga, sin agregar una caja al DOM: por eso es un atributo y no un elemento.
  // eslint-disable-next-line @angular-eslint/component-selector
  selector: '[saSkeletonRegion]',
  template: '<ng-content />',
  styleUrl: './sa-skeleton-region.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { class: 'sa-skr', '[class.sa-skr-loading]': 'loading()', '[attr.aria-busy]': 'loading() ? "true" : null' },
})
export class SaSkeletonRegion {
  readonly loading = input(false, { alias: 'saSkeletonRegion', transform: booleanAttribute });

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
  private readonly renderer = inject(Renderer2);
  private readonly injector = inject(Injector);
  private readonly onServer = isPlatformServer(inject(PLATFORM_ID));
  private wasLoading = false;
  private revealTimer: ReturnType<typeof setTimeout> | undefined;
  private barsObserver: MutationObserver | null = null;

  constructor() {
    effect(() => {
      const loading = this.loading();
      untracked(() => (loading ? this.start() : this.reveal()));
    });
    inject(DestroyRef).onDestroy(() => {
      clearTimeout(this.revealTimer);
      this.barsObserver?.disconnect();
    });
  }

  private start(): void {
    this.wasLoading = true;
    clearTimeout(this.revealTimer);
    this.renderer.removeClass(this.host, 'sa-skr-reveal');
    afterNextRender(
      () => {
        if (!this.loading()) return;
        this.sizeBars();
        this.watchBars();
      },
      { injector: this.injector },
    );
  }

  /** Numera las filas y piezas sueltas en el orden en que se ven (la escalera) y deja `sa-skr-reveal` mientras las barras se van. */
  private reveal(): void {
    if (!this.wasLoading) return;
    this.wasLoading = false;
    // Lo del servidor sale ya dibujado: con la marca puesta, el navegador volvería a animarlo todo al abrir.
    if (this.onServer) return;
    this.barsObserver?.disconnect();
    this.renderer.addClass(this.host, 'sa-skr-reveal');
    this.host.style.setProperty('--sk-reveal-ms', `${REVEAL_MS}ms`);
    this.host.style.setProperty('--sk-reveal-step', `${REVEAL_STEP_MS}ms`);
    afterNextRender(
      () => {
        // Las barras que se retiran quedan del largo del dato que entra.
        this.sizeBars();
        const pieces = Array.from(this.host.querySelectorAll<HTMLElement>('[data-sk-row], [data-sk-dynamic]')).filter((el) => {
          // Una pieza dentro de una fila se retira con su fila (hereda su número).
          const row = el.parentElement?.closest('[data-sk-row]');
          return !row || !this.host.contains(row);
        });
        const tops = pieces.map((el) => el.getBoundingClientRect().top);
        const seen = pieces.filter((el, index) => {
          const visible = tops[index] < window.innerHeight && tops[index] > -OFFSCREEN_MARGIN_PX;
          el.classList.toggle('sa-skr-offscreen', !visible);
          return visible;
        });
        // Con más piezas que escalones se reparten entre todas, en orden: una lista larga no tarda más que una corta.
        const steps = Math.min(REVEAL_MAX_STEPS, Math.max(0, seen.length - 1));
        seen.forEach((el, index) => el.style.setProperty('--sk-i', String(seen.length > 1 ? Math.round((index * steps) / (seen.length - 1)) : 0)));
        clearTimeout(this.revealTimer);
        this.revealTimer = setTimeout(() => this.renderer.removeClass(this.host, 'sa-skr-reveal'), REVEAL_MS + steps * REVEAL_STEP_MS);
      },
      { injector: this.injector },
    );
  }

  /** Le da a cada barra el largo de su texto. Primero se mide todo y después se escribe, para calcular la región una sola vez. */
  private sizeBars(): void {
    const all = Array.from(this.host.querySelectorAll<HTMLElement>(TEXT_PIECES));
    const given = (el: HTMLElement): boolean => el.style.getPropertyValue('--sk-w') !== '';
    for (const el of all) if (given(el)) el.style.removeProperty('--sk-bar');
    const pieces = all.filter((el) => !given(el));
    const sizes = pieces.map((el) => {
      const box = el.getBoundingClientRect();
      const lines = box.width > 0 ? textLines(el, box) : [];
      if (lines.length === 0) return null;
      if (el.hasAttribute('data-sk-lines')) return { name: '--sk-mask', value: linesMask(lines, box, parseFloat(getComputedStyle(el).fontSize) || 16) };
      const left = Math.min(...lines.map((line) => line.left));
      const width = Math.max(...lines.map((line) => line.left + line.width)) - Math.max(0, left);
      // El relleno mide igual en cualquier grosor, y un texto en negrita ocupa un poco más.
      const bold = isFiller(el.textContent ?? '') && Number(getComputedStyle(el).fontWeight) >= BOLD_WEIGHT;
      return { name: '--sk-bar', value: `${bold ? Math.max(width, Math.min(width * BOLD_WIDER, roomFor(el, box))) : width}px` };
    });
    pieces.forEach((el, index) => {
      const size = sizes[index];
      if (size) el.style.setProperty(size.name, size.value);
    });
  }

  /** Mientras carga las filas de relleno pueden cambiar (llegó la pista): las barras se vuelven a medir antes de pintarse. */
  private watchBars(): void {
    this.barsObserver?.disconnect();
    if (typeof MutationObserver === 'undefined') return;
    this.barsObserver = new MutationObserver(() => this.sizeBars());
    this.barsObserver.observe(this.host, { childList: true, subtree: true, characterData: true });
  }
}
