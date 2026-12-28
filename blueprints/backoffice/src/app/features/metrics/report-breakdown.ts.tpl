import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { BreakdownRow, ReportBreakdownData } from '@features/metrics/services/reports.service';
import { SaDonut } from '@shared/components/sa-donut/sa-donut';
import { formatPrice } from '@shared/utils/format-price';

/** Más colores que estos no se distinguen: lo que sobra se junta en «Otros». */
const SLOTS = 8;
const OTHER = 'var(--app-text-subtle)';

/** Las barras por marca y las donas por categoría y por tipo, de lo vendido en el periodo o de lo que hay en inventario. */
@Component({
  selector: '__PREFIX__-report-breakdown',
  imports: [SaDonut],
  template: `
    <div class="grid min-w-0 gap-4 lg:grid-cols-3">
      <article class="breakdown-card" data-group="brand">
        <h3 class="text-caption-1-bold text-(--app-text-color)">Por marca</h3>
        <ul class="grid grid-cols-[minmax(0,7rem)_minmax(0,1fr)_auto] items-center gap-x-3 gap-y-3">
          @for (row of brands(); track $index) {
            <!-- Todas las filas comparten columnas: el riel mide lo mismo sin importar lo ancho de cada cifra. -->
            <li class="col-span-3 grid grid-cols-subgrid items-center" data-sk-row [title]="row.name + ': ' + row.detail">
              <span class="truncate text-caption-1-regular text-(--app-text-color)" data-sk-dynamic>{{ row.name }}</span>&ngsp;
              <span class="bar-track" aria-hidden="true"><span class="bar-fill" [style.width.%]="row.fill"></span></span>
              <span class="text-caption-1-bold tabular-nums text-(--app-text-color)" data-sk-dynamic>{{ row.label }}</span>
            </li>
          } @empty {
            <li class="col-span-3 text-caption-1-regular text-(--app-text-muted)">Todavía no hay marcas.</li>
          }
        </ul>
      </article>

      @for (chart of donuts(); track chart.group) {
        <article class="breakdown-card" [attr.data-group]="chart.group">
          <h3 class="text-caption-1-bold text-(--app-text-color)">{{ chart.title }}</h3>
          <div class="flex flex-wrap items-center gap-5">
            <sa-donut [segments]="chart.segments">
              <span class="text-body-1-bold text-(--app-text-color)" data-sk-dynamic>{{ chart.total }}</span>
              <span class="text-caption-2-regular text-(--app-text-subtle)">{{ chart.total === 1 ? 'unidad' : 'unidades' }}</span>
            </sa-donut>
            <ul class="flex min-w-0 flex-1 basis-40 flex-col gap-1.5">
              @for (row of chart.rows; track $index) {
                <li class="flex items-center gap-2" data-sk-row>
                  <span class="size-2.5 shrink-0 rounded-sm" [style.background]="row.color" aria-hidden="true"></span>
                  <span class="min-w-0 flex-1 truncate text-caption-1-regular text-(--app-text-color)" data-sk-dynamic>{{ row.name }}</span>&ngsp;
                  <span class="text-caption-1-bold tabular-nums text-(--app-text-color)" data-sk-dynamic>{{ row.value }}</span>
                </li>
              } @empty {
                <li class="text-caption-1-regular text-(--app-text-muted)">Todavía no hay datos.</li>
              }
            </ul>
          </div>
        </article>
      }
    </div>
  `,
  styleUrl: './report-breakdown.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ReportBreakdown {
  readonly breakdown = input.required<ReportBreakdownData>();
  readonly measure = input.required<'sales' | 'stock'>();

  private units(row: BreakdownRow): number {
    return this.measure() === 'sales' ? row.units : row.stock;
  }

  /** Las barras miden una sola cosa (dinero vendido o unidades en existencia): un solo color. */
  protected readonly brands = computed(() => {
    const sales = this.measure() === 'sales';
    const amount = (row: BreakdownRow) => (sales ? row.total : row.stock);
    const rows = [...this.breakdown().brand].sort((a, b) => amount(b) - amount(a));
    const top = Math.max(0, ...rows.map(amount));
    return rows.map((row) => ({
      name: row.name,
      fill: top ? Math.round((amount(row) / top) * 100) : 0,
      label: sales ? formatPrice(row.total) : String(row.stock),
      detail: sales ? `${formatPrice(row.total)}, ${row.units} unidades` : `${row.stock} unidades`,
    }));
  });

  protected readonly donuts = computed(() => [this.donut('category', 'Por categoría'), this.donut('type', 'Por tipo')]);

  private donut(group: 'category' | 'type', title: string) {
    const entries = this.breakdown()[group];
    // El color sigue a la entrada y no a su puesto: es el mismo en ventas y en inventario.
    const order = entries.map((entry) => entry.name).sort((a, b) => a.localeCompare(b));
    const sorted = [...entries].sort((a, b) => this.units(b) - this.units(a));
    const shown = sorted.length > SLOTS ? sorted.slice(0, SLOTS - 1) : sorted;
    const rows = shown.map((entry) => ({ name: entry.name, value: this.units(entry), color: `var(--chart-${(order.indexOf(entry.name) % SLOTS) + 1})` }));
    if (sorted.length > shown.length) rows.push({ name: 'Otros', value: sorted.slice(shown.length).reduce((sum, entry) => sum + this.units(entry), 0), color: OTHER });
    return { group, title, rows, segments: rows.map(({ value, color }) => ({ value, color })), total: rows.reduce((sum, row) => sum + row.value, 0) };
  }
}
