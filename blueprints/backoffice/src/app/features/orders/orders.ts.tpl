import { dialedPhone } from '@shared/utils/format-phone-number';
import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { ActivatedRoute } from '@angular/router';
import { of } from 'rxjs';

import { ORDER_STATUS, OrdersService, type AdminOrder, type OrderStatus, type OrdersSummary } from '@shared/orders/orders.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import { SessionService } from '@core/session/session.service';
import { SaButton, SaModal, SaTable, SaTextarea, SaInput } from '@shared/components';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { CURRENCY_SYMBOL, formatPrice } from '@shared/utils/format-price';
import { AlertService } from '@shared/services/alert.service';
import { SaTooltip } from '@shared/components/sa-tooltip/sa-tooltip.directive';
import { SaChip, STATE_COLORS } from '@shared/components/sa-chip/sa-chip';

/** Cada estado con su color y su icono: lo que espera pago en ámbar, por revisar en azul, lo aprobado en verde. */
const STATUS_CHIP: Readonly<Record<OrderStatus, { readonly color: string; readonly icon: string }>> = {
  pending: { color: STATE_COLORS.inactive, icon: 'Clock' },
  review: { color: '#0ea5e9', icon: 'Eye' },
  approved: { color: STATE_COLORS.active, icon: 'CircleCheck' },
  rejected: { color: STATE_COLORS.blocked, icon: 'CloseCircle' },
  cancelled: { color: STATE_COLORS.blocked, icon: 'Cancel' },
};

/** En el orden de `ORDER_STATUS`: la pista del skeleton trae la posición. */
const STATUSES = Object.keys(ORDER_STATUS) as OrderStatus[];

const FILTERS: readonly { readonly status: OrderStatus | ''; readonly label: string }[] = [
  { status: '', label: 'Todas' },
  { status: 'review', label: 'Por revisar' },
  { status: 'pending', label: 'Sin pagar' },
  { status: 'approved', label: 'Aprobadas' },
  { status: 'rejected', label: 'Rechazadas' },
  { status: 'cancelled', label: 'Canceladas' },
];

/** Las órdenes de la tienda: se revisa el comprobante y se aprueba, rechaza o cancela. */
/** Hasta dónde se busca el pedido de un aviso: 4 tandas de 50, de sobra para los de una semana. */
const SEARCHED_PAGES = 4;
const SEARCH_SIZE = 50;

@Component({
  selector: '__PREFIX__-orders',
  imports: [SaChip, DatePipe, SaButton, SaKpiGrid, SaModal, SaPageHero, SaTable, SaTextarea, SaTooltip, SaInput],
  templateUrl: './orders.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Orders {
  protected readonly currency = CURRENCY_SYMBOL;
  private readonly alerts = inject(AlertService);
  private readonly orders = inject(OrdersService);
  protected readonly session = inject(SessionService);
  protected readonly filters = FILTERS;
  protected readonly statusNames = ORDER_STATUS;
  protected readonly price = formatPrice;
  /** Las filas por página elegidas en la tabla. */
  protected readonly size = signal(10);
  protected readonly chip = STATUS_CHIP;
  protected readonly dialed = dialedPhone;
  /**
   * La miniatura de un producto. Si tu almacenamiento reduce fotos al vuelo (Cloudflare Images, imgix, Supabase
   * transforms), pide aquí la de 128 px: la foto guardada pesa cientos de KB.
   */
  protected thumb(image: string): string {
    return image;
  }
  protected readonly columns: SaTableColumn[] = [
    { field: 'number', header: 'Pedido' },
    { field: 'name', header: 'Cliente' },
    { field: 'total', header: 'Total' },
    { field: 'status', header: 'Estado' },
    { field: 'createdAt', header: 'Fecha' },
    { field: 'actions', header: 'Acciones', align: 'center', width: '8rem' },
  ];

  protected readonly status = signal<OrderStatus | ''>('');
  private page = 0;
  /** El pedido que pide la dirección: una búsqueda anterior que llegue tarde ya no abre nada. */
  private wanted: string | null = null;
  /** Solo cuenta la respuesta de la última lectura: un filtro, una página o un aviso pueden pisarse. */
  private latest = 0;
  /** Al cambiar de filtro, la tabla vuelve a la primera página. */
  protected readonly reset = signal(0);
  protected readonly rows = signal<AdminOrder[]>([]);
  protected readonly total = signal(0);
  protected readonly loading = signal(false);
  protected readonly error = signal('');

  private readonly skeleton = inject(SkeletonRowsService);
  private readonly summary = signal<OrdersSummary | null>(null);
  protected readonly loadingSummary = computed(() => this.loading() && !this.summary());
  protected readonly pendingRows = computed<AdminOrder[]>(() =>
    this.skeleton.pending('orders', 'rows', { number: '1001', name: 'Nombre y apellido', email: 'correo@ejemplo.com', total: 0, createdAt: Date.parse('2026-01-01T12:00:00Z'), status: 0, store: false }, 10).map(
      (row) => ({ id: row.id, number: row.number, name: row.name, email: row.email, total: row.total, status: STATUSES[row.status] ?? 'pending', channel: row.store ? 'store' : 'web', createdAt: new Date(row.createdAt).toISOString() }) as unknown as AdminOrder,
    ),
  );
  protected readonly kpis = computed<readonly SaKpi[]>(() => {
    const summary = this.summary() ?? (this.loading() ? this.skeleton.figures('orders', { review: 0, pending: 0, approved: 0, rejected: 0, cancelled: 0, reviewAmount: 0, approvedAmount: 0 }) : null);
    return [
      { label: 'Por revisar', value: summary?.review ?? '—', meta: summary ? `${this.price(summary.reviewAmount)} en espera` : '', icon: 'Receipt', live: true },
      { label: 'Sin pagar', value: summary?.pending ?? '—', meta: 'Con unidades apartadas', icon: 'Clock' },
      { label: 'Aprobadas', value: summary?.approved ?? '—', meta: summary ? `${this.price(summary.approvedAmount)} vendidos` : '', icon: 'CircleCheck', live: true },
      { label: 'Rechazadas y canceladas', value: summary ? summary.rejected + summary.cancelled : '—', meta: summary ? `${summary.cancelled} canceladas` : '', icon: 'X', live: true },
    ];
  });

  protected readonly detailOpen = signal(false);
  protected readonly selected = signal<AdminOrder | null>(null);
  protected readonly receipt = signal('');
  protected readonly receiptError = signal('');
  protected readonly receiptIsPdf = computed(() => this.selected()?.receiptPath?.endsWith('.pdf') ?? false);
  protected readonly reason = signal('');
  /** Lo que se escribe como costo de envío. */
  protected readonly shipping = signal('');
  protected readonly shippingAmount = computed(() => {
    const written = String(this.shipping()).trim();
    const amount = Number(written);
    return written && amount >= 0 && amount <= 100000 ? amount : null;
  });
  protected readonly confirmingCancel = signal(false);
  protected readonly saving = signal(false);
  protected readonly canManage = computed(() => this.session.hasPermission('orders.manage'));

  constructor() {
    // Una notificación llega con el pedido que hay que abrir.
    // Se escucha la dirección: la campana puede pedir otro pedido estando ya en esta pantalla.
    const route = inject(ActivatedRoute, { optional: true });
    (route?.queryParamMap ?? of(route?.snapshot.queryParamMap)).pipe(takeUntilDestroyed()).subscribe((query) => this.follow(query?.get('status') ?? null, query?.get('order') ?? null));
    inject(DestroyRef).onDestroy(this.orders.watchReceipts(() => void this.load()));
  }

  private follow(status: string | null, wanted: string | null): void {
    if (status && status in ORDER_STATUS && status !== this.status()) {
      this.status.set(status as OrderStatus);
      this.page = 0;
    }
    this.wanted = wanted;
    void this.load().then(() => this.reveal(wanted));
  }

  /** Abre el pedido que trae un aviso, también si ya no está en la primera página de su filtro. */
  private async reveal(wanted: string | null): Promise<void> {
    if (!wanted) return;
    const status = this.status();
    const pages = Math.min(SEARCHED_PAGES, Math.ceil(this.total() / SEARCH_SIZE));
    let order = this.rows().find((row) => row.id === wanted);
    try {
      for (let page = 0; !order && page < pages && wanted === this.wanted; page++) {
        order = (await this.orders.list(status, page, SEARCH_SIZE)).items.find((row) => row.id === wanted);
      }
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudo abrir el pedido.');
    }
    // Si mientras tanto abrió otro a mano, ese se queda.
    if (order && wanted === this.wanted && !this.detailOpen()) this.open(order);
  }

  protected asOrder(row: unknown): AdminOrder {
    return row as AdminOrder;
  }

  protected async load(): Promise<void> {
    const request = ++this.latest;
    this.loading.set(true);
    this.error.set('');
    try {
      const { items, total, summary } = await this.orders.list(this.status(), this.page, this.size());
      if (request !== this.latest) return;
      // La página se quedó vacía (se revisó su única orden): se vuelve a la anterior con datos.
      if (!items.length && this.page > 0) {
        this.page = Math.max(0, Math.min(this.page - 1, Math.ceil(total / this.size()) - 1));
        return await this.load();
      }
      this.rows.set([...items]);
      this.total.set(total);
      this.summary.set(summary ?? null);
      if (!this.status() && !this.page) {
        const seen = items.map((order) => ({ number: String(order.number), name: order.name, email: order.email, total: order.total, createdAt: Date.parse(order.createdAt) || 0, status: STATUSES.indexOf(order.status), store: order.channel === 'store' }));
        this.skeleton.learn('orders', { rows: seen, ...(summary && { summary: [summary] }) });
      }
    } catch (failure) {
      if (request === this.latest) this.error.set(failure instanceof Error ? failure.message : 'No se pudieron cargar las órdenes.');
    } finally {
      if (request === this.latest) this.loading.set(false);
    }
  }

  protected filter(status: OrderStatus | ''): void {
    this.status.set(status);
    this.page = 0;
    this.reset.update((value) => value + 1);
    void this.load();
  }

  protected goTo(page: number, size: number): void {
    if (page === this.page && size === this.size()) return;
    this.size.set(size);
    this.page = page;
    void this.load();
  }

  protected open(order: AdminOrder): void {
    this.selected.set(order);
    this.receipt.set('');
    this.receiptError.set('');
    this.reason.set('');
    this.shipping.set(order.shippingCost == null ? '' : String(order.shippingCost));
    this.confirmingCancel.set(false);
    this.detailOpen.set(true);
    if (order.receiptPath) void this.readReceipt(order.receiptPath);
  }

  protected review(approve: boolean): Promise<void> {
    return this.change((order) => this.orders.review(order.id, approve, approve ? '' : this.reason().trim()), approve ? 'Pago aprobado' : 'Comprobante rechazado');
  }

  protected cancel(): Promise<void> {
    return this.change((order) => this.orders.cancel(order.id), this.selected()?.channel === 'store' ? 'Venta anulada' : 'Pedido cancelado');
  }

  protected async saveShipping(): Promise<void> {
    const amount = this.shippingAmount();
    if (amount === null) return;
    await this.change((order) => this.orders.setShipping(order.id, amount), 'Envío guardado y cliente avisado');
  }

  protected async readReceipt(path: string): Promise<void> {
    this.receiptError.set('');
    try {
      const url = await this.orders.receiptUrl(path);
      if (this.selected()?.receiptPath === path) this.receipt.set(url);
    } catch (failure) {
      if (this.selected()?.receiptPath === path) this.receiptError.set(failure instanceof Error ? failure.message : 'No se pudo abrir el comprobante.');
    }
  }

  private async change(action: (order: AdminOrder) => Promise<void>, done: string): Promise<void> {
    const order = this.selected();
    if (!order || this.saving()) return;
    this.saving.set(true);
    let failed = '';
    try {
      await action(order);
      this.alerts.showSuccess(done, `Pedido #${order.number}`);
    } catch (failure) {
      failed = failure instanceof Error ? failure.message : 'No se pudo completar.';
      this.alerts.showError('No se pudo completar', failed);
    }
    // Haya salido bien o no, lo que se ve tiene que ser lo que hay en la base.
    this.detailOpen.set(false);
    await this.load();
    if (failed) this.error.set(failed);
    this.saving.set(false);
  }
}
