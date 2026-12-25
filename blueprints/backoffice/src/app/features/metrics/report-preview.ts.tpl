import { ChangeDetectionStrategy, Component, ElementRef, computed, effect, inject, input, model, signal, viewChild } from '@angular/core';

import { SaButton, SaModal, SaTabs } from '@shared/components';
import { downloadReport, pdfFile } from './report-files';
import { PDF_PRINTER, PDF_RENDERER } from './report-pdf-view';
import type { ReportRange } from './report-range';
import type { ReportSheet } from './report-sheets';
import { ReportTable } from './report-table';
import { ReportViewer } from './report-viewer';

/** La vista previa de los dos archivos antes de bajarlos: el PDF dibujado con pdf.js y el Excel hoja por hoja. */
@Component({
  selector: '__PREFIX__-report-preview',
  imports: [SaButton, SaModal, SaTabs, ReportTable, ReportViewer],
  template: `
    <sa-modal [(visible)]="visible" title="Vista previa del reporte" titleIcon="FileText" [draggable]="false" [resizable]="false" [showFooter]="true" [width]="maximized() ? '100vw' : 'min(96vw, 80rem)'" [styleClass]="maximized() ? 'max-h-[100dvh]! rounded-none!' : ''">
      @if (visible()) {
        <div class="flex min-w-0 flex-col gap-2" [class]="maximized() ? 'h-[calc(100dvh-11.5rem)]' : 'h-[calc(90dvh-11.5rem)]'">
          <sa-tabs [tabs]="formats" [(active)]="format" ariaLabel="Formato del archivo" />
          @if (format() === 'excel') {
            <sa-tabs [tabs]="sheetTabs()" [(active)]="sheetTitle" size="compact" ariaLabel="Hoja del Excel" />
          } @else if (status()) {
            <p class="text-caption-1-regular text-(--app-text-muted)" role="status">{{ status() }}</p>
          }
          <__PREFIX__-report-viewer [mode]="format() === 'pdf' ? 'pages' : 'sheet'" [pageCount]="format() === 'pdf' ? pageCount() : 0" [(maximized)]="maximized" (print)="print()">
            @if (format() === 'pdf') {
              <div class="flex flex-col gap-3" #pages></div>
            } @else if (sheet(); as current) {
              <__PREFIX__-report-table [sheet]="current" fullHeight />
            }
          </__PREFIX__-report-viewer>
        </div>
      }
      <div modal-footer class="flex flex-wrap items-center justify-end gap-2">
        @if (failure()) {
          <p class="mr-auto text-caption-1-regular text-(--app-error-color)" role="alert">{{ failure() }}</p>
        }
        <sa-button size="small" variant="outlined" icon="Download" label="Descargar Excel" (onClick)="download('excel')" />
        <sa-button size="small" icon="Download" label="Descargar PDF" (onClick)="download('pdf')" />
      </div>
    </sa-modal>
  `,
  // Cerrado no muestra nada: tampoco ocupa sitio (ni separación) en la página.
  host: { class: 'contents' },
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ReportPreview {
  readonly visible = model(false);
  readonly sheets = input.required<readonly ReportSheet[]>();
  readonly range = input.required<ReportRange>();

  private readonly render = inject(PDF_RENDERER);
  private readonly printer = inject(PDF_PRINTER);
  private readonly pages = viewChild<ElementRef<HTMLElement>>('pages');
  protected readonly formats = [
    { id: 'pdf', label: 'PDF' },
    { id: 'excel', label: 'Excel' },
  ];
  protected readonly format = signal('pdf');
  protected readonly status = signal('');
  protected readonly failure = signal('');
  protected readonly pageCount = signal(0);
  protected readonly maximized = signal(false);
  protected readonly sheetTitle = signal('Resumen');
  protected readonly sheetTabs = computed(() => this.sheets().map((sheet) => ({ id: sheet.title, label: sheet.title })));
  protected readonly sheet = computed(() => this.sheets().find((sheet) => sheet.title === this.sheetTitle()));

  constructor() {
    effect(() => {
      const host = this.pages()?.nativeElement;
      if (host) void this.draw(host, this.sheets(), this.range());
    });
  }

  private async draw(host: HTMLElement, sheets: readonly ReportSheet[], range: ReportRange): Promise<void> {
    this.status.set('Preparando el PDF…');
    this.pageCount.set(0);
    try {
      await this.render(await pdfFile(sheets, range), host);
      this.pageCount.set(host.querySelectorAll('canvas').length);
      this.status.set('');
    } catch {
      this.status.set('No se pudo mostrar la vista previa. El archivo se puede descargar igual.');
    }
  }

  protected async print(): Promise<void> {
    this.failure.set('');
    try {
      await this.printer(await pdfFile(this.sheets(), this.range()));
    } catch {
      this.failure.set('No se pudo imprimir. Descarga el PDF e imprímelo desde ahí.');
    }
  }

  protected async download(format: 'pdf' | 'excel'): Promise<void> {
    this.failure.set('');
    await downloadReport(format, this.sheets(), this.range()).catch(() => this.failure.set('No se pudo crear el archivo. Inténtalo de nuevo.'));
  }
}
