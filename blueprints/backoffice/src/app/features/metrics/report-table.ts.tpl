import { ChangeDetectionStrategy, Component, booleanAttribute, computed, input } from '@angular/core';

import { SaTable, type SaTableColumn } from '@shared/components/sa-table/sa-table';
import { cellText, columnAlign, type ReportSheet } from './report-sheets';

/** Una hoja del reporte con la tabla del panel: en Métricas y en la vista previa del Excel. */
@Component({
  selector: '__PREFIX__-report-table',
  imports: [SaTable],
  template: `
    <div class="min-w-0 rounded-2xl" role="group" [attr.aria-label]="sheet().title" [class.max-h-96]="!fullHeight() && !paged()" [class.overflow-auto]="!fullHeight() && !paged()" [attr.data-sk-dynamic]="loading() ? '' : null" data-sk-box>
      <sa-table [value]="rows()" [columns]="columns()" dataKey="id" [paginator]="paged()" [rows]="10" [rowsPerPageOptions]="[10, 25, 50]" [tableMinWidth]="minWidth()" emptyMessage="Sin datos en este periodo" />
    </div>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ReportTable {
  readonly sheet = input.required<ReportSheet>();
  /**
   * Sin alto máximo propio: quien la contiene se desplaza y el encabezado se queda pegado allí. No puede llamarse
   * `unbounded`: el navegador oculta los elementos que llevan ese atributo.
   */
  readonly fullHeight = input(false, { transform: booleanAttribute });
  /** De diez en diez, con el paginador de las demás tablas. */
  readonly paged = input(false, { transform: booleanAttribute });
  /** Mientras carga, la tabla entera es un recuadro. */
  readonly loading = input(false);

  /** Suma de los anchos de la hoja, en caracteres: cada columna pide su parte, como en el Excel. */
  private readonly total = computed(() => this.sheet().columns.reduce((sum, column) => sum + column.width, 0));
  protected readonly minWidth = computed(() => `${this.total() / 2}rem`);
  protected readonly columns = computed<SaTableColumn[]>(() =>
    this.sheet().columns.map((column, index) => {
      // Una línea entre columnas, como en una hoja de cálculo.
      const line = index ? 'border-l border-(--app-border-color)' : '';
      return {
        field: String(index),
        header: column.label,
        width: `${(column.width / this.total()) * 100}%`,
        align: columnAlign(index),
        headerClass: line,
        cellClass: column.numeric ? `${line} tabular-nums` : line,
      };
    }),
  );
  protected readonly rows = computed(() => this.sheet().rows.map((row, id) => ({ id, ...row.map(cellText) })));
}
