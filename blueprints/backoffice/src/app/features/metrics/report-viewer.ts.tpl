import { ChangeDetectionStrategy, Component, ElementRef, computed, effect, input, model, output, signal, viewChild } from '@angular/core';

import { SaButton } from '@shared/components';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';

const STEPS = [50, 75, 100, 125, 150, 200, 300];
/** Ancho de una página carta al 100 %. */
const PAGE_WIDTH = 816;

/**
 * El visor de la vista previa: acercar, alejar y ajustar al ancho; pasar de página e imprimir cuando lo que muestra son
 * páginas; y usar toda la pantalla. Lo que se ve llega proyectado.
 */
@Component({
  selector: '__PREFIX__-report-viewer',
  imports: [SaButton, SaTooltip],
  template: `
    <div class="report-tools flex min-w-0 flex-nowrap items-center gap-0 rounded-lg sm:gap-1 border border-(--app-border-color) bg-(--app-panel-bg) px-1 py-1 sm:px-2" role="toolbar" aria-label="Herramientas de la vista previa">
      @if (mode() === 'pages' && pageCount()) {
        <sa-button size="small" variant="text" icon="ChevronLeft" ariaLabel="Página anterior" saTooltip="Página anterior" tooltipPosition="bottom" [showDelay]="300" [disabled]="page() === 1" (onClick)="go(page() - 1)" />
        <span class="whitespace-nowrap text-caption-1-regular tabular-nums text-(--app-text-color)" aria-live="polite"><span class="max-sm:hidden">Página </span>{{ page() }} de {{ pageCount() }}</span>
        <sa-button size="small" variant="text" icon="ChevronRight" ariaLabel="Página siguiente" saTooltip="Página siguiente" tooltipPosition="bottom" [showDelay]="300" [disabled]="page() === pageCount()" (onClick)="go(page() + 1)" />
      }
      <span class="mx-auto"></span>
      <sa-button size="small" variant="text" icon="ZoomOut" ariaLabel="Alejar" saTooltip="Alejar" tooltipPosition="bottom" [showDelay]="300" [disabled]="percent() === steps[0]" (onClick)="step(-1)" />
      <span class="min-w-9 text-center sm:min-w-12 text-caption-1-regular tabular-nums text-(--app-text-color)" aria-live="polite">{{ zoom() === 'fit' ? 'Ancho' : percent() + '%' }}</span>
      <sa-button size="small" variant="text" icon="ZoomIn" ariaLabel="Acercar" saTooltip="Acercar" tooltipPosition="bottom" [showDelay]="300" [disabled]="percent() === steps[steps.length - 1]" (onClick)="step(1)" />
      <sa-button size="small" variant="text" icon="MoveHorizontal" class="max-sm:hidden" ariaLabel="Ajustar al ancho" saTooltip="Ajustar al ancho" tooltipPosition="bottom" [showDelay]="300" [ariaPressed]="zoom() === 'fit'" (onClick)="zoom.set('fit')" />
      @if (mode() === 'pages') {
        <sa-button size="small" variant="text" icon="Printer" ariaLabel="Imprimir" saTooltip="Imprimir" tooltipPosition="bottom" [showDelay]="300" (onClick)="print.emit()" />
      }
      <sa-button size="small" variant="text" [icon]="maximized() ? 'Minimize2' : 'Maximize2'" [ariaLabel]="maximized() ? 'Salir de pantalla completa' : 'Pantalla completa'" [saTooltip]="maximized() ? 'Salir de pantalla completa' : 'Pantalla completa'" tooltipPosition="bottom" [showDelay]="300" (onClick)="maximized.set(!maximized())" />
    </div>
    <div #scroll class="min-h-0 flex-1 overflow-auto rounded-lg border border-(--app-border-color) bg-(--app-panel-muted-bg) p-3" [class.pt-0]="mode() === 'sheet'" (scroll)="track()">
      <div #content class="flex flex-col gap-3" data-viewer-content [style.--page-width]="pageWidth()" [style.zoom]="sheetZoom()">
        <ng-content />
      </div>
    </div>
  `,
  host: { class: 'flex min-h-0 min-w-0 flex-1 flex-col gap-2' },
  // En un teléfono los botones se estrechan para que la barra quepa en una sola fila.
  styles: '@media (max-width: 40rem) { :host ::ng-deep .report-tools .sa-btn { width: 1.875rem; min-width: 1.875rem; padding-inline: 0; } }',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ReportViewer {
  /** `pages` son las hojas de un PDF; `sheet`, una tabla. */
  readonly mode = input<'pages' | 'sheet'>('pages');
  readonly pageCount = input(0);
  readonly maximized = model(false);
  readonly print = output<void>();

  private readonly scroll = viewChild.required<ElementRef<HTMLElement>>('scroll');
  private readonly content = viewChild.required<ElementRef<HTMLElement>>('content');
  protected readonly steps = STEPS;
  protected readonly zoom = signal<number | 'fit'>(100);
  protected readonly page = signal(1);
  protected readonly percent = computed(() => {
    const zoom = this.zoom();
    return zoom === 'fit' ? 100 : zoom;
  });
  /** El 100 % es la hoja entera sin pasarse del ancho que hay: en un teléfono no hace falta desplazarse de lado. */
  protected readonly pageWidth = computed(() => (this.zoom() === 'fit' ? '100%' : `calc(min(100%, ${PAGE_WIDTH}px) * ${this.percent() / 100})`));
  /** Una tabla no tiene ancho de página: se agranda entera. */
  protected readonly sheetZoom = computed(() => (this.mode() === 'sheet' ? this.percent() / 100 : null));

  constructor() {
    // Otro archivo o el mismo dibujado de nuevo: se empieza por la primera página.
    effect(() => {
      this.mode();
      this.pageCount();
      this.page.set(1);
    });
  }

  protected step(direction: 1 | -1): void {
    const current = this.percent();
    const next = direction > 0 ? STEPS.find((value) => value > current) : [...STEPS].reverse().find((value) => value < current);
    if (next) this.zoom.set(next);
  }

  protected go(page: number): void {
    this.page.set(page);
    this.canvases()[page - 1]?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }

  /** La página que ocupa la parte de arriba de la vista. */
  protected track(): void {
    const view = this.scroll().nativeElement.getBoundingClientRect();
    const reached = this.canvases().filter((canvas) => canvas.getBoundingClientRect().top <= view.top + view.height / 3).length;
    if (reached) this.page.set(reached);
  }

  private canvases(): HTMLCanvasElement[] {
    return Array.from(this.content().nativeElement.querySelectorAll('canvas'));
  }
}
