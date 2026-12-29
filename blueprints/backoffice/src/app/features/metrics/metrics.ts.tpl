import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { ReportsService, type SalesReport } from '@features/metrics/services/reports.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import type { OrderStatus } from '@shared/orders/orders.service';
import { isFiller } from '@shared/utils/skeleton-rows';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { ReportBreakdown } from './report-breakdown';
import { SessionService } from '@core/session/session.service';
import { SaButton, SaDatepicker } from '@shared/components';
import { formatPrice } from '@shared/utils/format-price';
import { businessToday, presetRange, withDate, type RangePreset, type ReportRange } from './report-range';
import { downloadReport } from './report-files';
import { ReportPreview } from './report-preview';
import { LOW_STOCK, inventorySummary, reportSheets, shortDate, stockState, type ReportSheetId } from './report-sheets';
import { ReportTable } from './report-table';
import { AlertService } from '@shared/services/alert.service';

const PRESETS: readonly { readonly id: RangePreset; readonly label: string }[] = [
  { id: 'today', label: 'Hoy' },
  { id: 'week', label: '7 días' },
  { id: 'month', label: 'Este mes' },
  { id: 'lastMonth', label: 'Mes pasado' },
  { id: 'custom', label: 'Elegir fechas' },
];
const STOCK_FILTERS = ['Todas', 'Agotado', 'Pocas', 'Con stock'] as const;
const STOCK_LABELS: Readonly<Record<(typeof STOCK_FILTERS)[number], string>> = { Todas: 'Todas', Agotado: 'Agotadas', Pocas: 'Pocas unidades', 'Con stock': 'Con stock' };

/** Métricas: lo vendido en un periodo y lo que queda en inventario, con sus gráficas y su reporte en PDF y Excel. */
@Component({
  selector: '__PREFIX__-metrics',
  imports: [FormsModule, SaButton, SaDatepicker, SaKpiGrid, SaPageHero, SaSkeletonRegion, ReportBreakdown, ReportPreview, ReportTable],
  templateUrl: './metrics.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Metrics {
  private readonly alerts = inject(AlertService);
  private readonly reports = inject(ReportsService);
  private readonly session = inject(SessionService);

  protected readonly presets = PRESETS;
  protected readonly stockFilters = STOCK_FILTERS;
  protected readonly stockLabels = STOCK_LABELS;
  protected readonly lowStock = LOW_STOCK;
  protected readonly price = formatPrice;
  protected readonly shortDate = shortDate;
  protected readonly canRead = computed(() => this.session.hasPermission('orders.read'));
  /** Se entra viendo las ventas del día; lo demás se elige. */
  protected readonly preset = signal<RangePreset>('today');
  protected readonly range = signal<ReportRange>(presetRange('today', businessToday()));
  /** Las cifras que se ven y el periodo que las pidió: archivos y gráfica salen de aquí, no de lo que se está eligiendo. */
  private readonly answer = signal<{ readonly report: SalesReport; readonly range: ReportRange } | null>(null);
  private readonly skeleton = inject(SkeletonRowsService);
  protected readonly report = computed(() => this.answer()?.report ?? null);
  /** La primera lectura todavía no llega. */
  protected readonly waiting = computed(() => this.loading() && !this.report());
  /** Lo que se dibuja: el reporte o, mientras llega el primero, uno de relleno con lo que anunció el API. */
  protected readonly view = computed(() => this.report() ?? (this.waiting() ? this.pendingReport() : null));
  protected readonly loaded = computed(() => this.answer()?.range ?? this.range());
  protected readonly notice = signal('');
  protected readonly error = signal('');
  protected readonly loading = signal(false);
  protected readonly previewOpen = signal(false);
  protected readonly stockFilter = signal<(typeof STOCK_FILTERS)[number]>('Todas');
  /** Solo cuenta la respuesta de la última lectura: dos cambios de periodo seguidos pueden llegar al revés. */
  private latest = 0;

  protected readonly sheets = computed(() => {
    const report = this.report();
    return report ? reportSheets(report) : [];
  });
  protected readonly bars = computed(() => {
    const days = this.view()?.days ?? [];
    const top = Math.max(0, ...days.map((day) => day.total));
    return days.map((day) => ({ ...day, height: top ? Math.round((day.total / top) * 100) : 0, label: `${shortDate(day.date)}: ${formatPrice(day.total)}, ${day.orders} ${day.orders === 1 ? 'pedido' : 'pedidos'}` }));
  });
  protected readonly best = computed(() => Math.max(0, ...(this.view()?.days ?? []).map((day) => day.total)));
  private readonly viewSheets = computed(() => {
    const view = this.view();
    return view ? reportSheets(view) : [];
  });
  private readonly sheet = (id: ReportSheetId) => this.viewSheets().find((entry) => entry.id === id);
  protected readonly inventory = computed(() => {
    const sheet = this.sheet('inventory');
    const filter = this.stockFilter();
    const rows = this.view()?.inventory ?? [];
    return sheet && (filter === 'Todas' ? sheet : { ...sheet, rows: sheet.rows.filter((_, index) => stockState(rows[index].stock) === filter) });
  });
  protected readonly stock = computed(() => inventorySummary(this.view()?.inventory ?? []));
  protected readonly soldProducts = computed(() => this.sheet('products'));
  protected readonly statuses = computed(() => this.sheet('statuses'));
  protected readonly kpis = computed<readonly SaKpi[]>(() => {
    const sales = this.view()?.sales;
    return [
      { id: 'total', label: 'Total vendido', value: sales ? formatPrice(sales.total) : '—', meta: 'Pedidos aprobados del periodo', icon: 'Receipt' },
      { id: 'orders', label: 'Pedidos aprobados', value: sales?.orders ?? '—', meta: 'Con el pago revisado', icon: 'CircleCheck' },
      { id: 'units', label: 'Unidades vendidas', value: sales?.units ?? '—', meta: 'Productos en esos pedidos', icon: 'Tag' },
      { id: 'average', label: 'Promedio por pedido', value: sales ? formatPrice(sales.average) : '—', meta: 'Sin contar el envío', icon: 'Star' },
    ];
  });

  private pendingReport(): SalesReport {
    const names = (list: 'brand' | 'category' | 'type') => this.skeleton.pending('metrics', list, { name: 'Nombre', units: 0, total: 0, stock: 0 }, 3);
    const inventory = this.skeleton.pending('metrics', 'inventory', { name: 'Nombre del producto', size: 'M', stock: 10, price: 0, published: true }, 0);
    return {
      sales: this.skeleton.figures('metrics', { total: 0, orders: 0, units: 0, average: 0 }),
      days: this.skeleton.pending('metrics', 'days', { date: businessToday(), total: 0, orders: 0 }, 0).map((day) => ({ ...day, date: isFiller(day.date) || !day.date ? businessToday() : day.date })),
      products: this.skeleton.pending('metrics', 'products', { name: 'Nombre del producto', size: 'M', units: 0, total: 0 }, 0),
      statuses: this.skeleton.pending('metrics', 'statuses', { status: 'approved', orders: 0, total: 0 }, 0).map((row) => ({ ...row, status: (isFiller(row.status) ? 'approved' : row.status) as OrderStatus })),
      inventory,
      breakdown: { brand: names('brand'), category: names('category'), type: names('type') },
    };
  }

  constructor() {
    if (this.canRead()) void this.load();
  }

  protected choose(preset: RangePreset): void {
    this.preset.set(preset);
    this.notice.set('');
    if (preset === 'custom') return;
    this.range.set(presetRange(preset, businessToday()));
    void this.load();
  }

  protected setDate(end: keyof ReportRange, value: string | null): void {
    if (!value || value === this.range()[end]) return;
    const { range, trimmed } = withDate(this.range(), end, value);
    this.range.set(range);
    this.notice.set(trimmed ? 'El periodo es de un año como máximo: ajustamos la otra fecha.' : '');
    void this.load();
  }

  protected async load(): Promise<void> {
    const request = ++this.latest;
    const range = this.range();
    this.loading.set(true);
    this.error.set('');
    try {
      const report = await this.reports.sales(range.from, range.to);
      if (request !== this.latest) return;
      this.answer.set({ report, range });
      if (this.preset() === 'today') {
        const { breakdown, days, products, statuses, inventory } = report;
        this.skeleton.learn('metrics', { summary: [report.sales], brand: breakdown?.brand ?? [], category: breakdown?.category ?? [], type: breakdown?.type ?? [], days, products, statuses, inventory: inventory ?? [] });
      }
    } catch (failure) {
      if (request !== this.latest) return;
      this.answer.set(null);
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo cargar el reporte.');
    } finally {
      if (request === this.latest) this.loading.set(false);
    }
  }

  protected download(format: 'pdf' | 'excel'): void {
    void downloadReport(format, this.sheets(), this.loaded()).then(
      () => this.alerts.showSuccess('Reporte descargado', format === 'pdf' ? 'PDF' : 'Excel'),
      () => {
        this.error.set('No se pudo crear el archivo. Inténtalo de nuevo.');
        this.alerts.showError('No se descargó el reporte', 'Inténtalo de nuevo.');
      },
    );
  }
}
