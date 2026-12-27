import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, computed, effect, inject, input, signal, untracked, viewChild } from '@angular/core';

import { SaTable } from '../../components/sa-table/sa-table';
import type { SaTableColumn } from '../../components/sa-table/sa-table.config';
import { AlertService } from '../../services/alert.service';
import { formatStorePrice } from '../section-content';
import { STORE_IMAGE } from '../store-image';
import { SaButton } from '../../components/sa-button/sa-button';
import { SaIcon } from '../../components/sa-icon/sa-icon';
import { STORE_ACCOUNT, type BankAccount, type Order, type OrderStatus } from './account-port';
import { SaNativeButton } from '../../components/sa-button/sa-native-button';

const STATUS: Readonly<Record<OrderStatus, string>> = {
  pending: 'Sin pagar',
  review: 'En revisión',
  rejected: 'Comprobante rechazado',
  approved: 'Aprobado',
  cancelled: 'Cancelado',
};
const CANCELLED: Readonly<Record<NonNullable<Order['cancelReason']>, string>> = {
  expired: 'No se subió el comprobante a tiempo.',
  customer: 'Lo cancelaste.',
  admin: 'Lo cancelamos. Si tienes dudas, escríbenos.',
};

/** Los pedidos de quien entró: dónde pagar, subir el comprobante y cancelar mientras no se ha pagado. */
@Component({
  selector: '__PREFIX__-my-orders',
  imports: [SaNativeButton, DatePipe, SaTable, SaButton, SaIcon],
  templateUrl: './store-orders.html',
  styleUrls: ['./store-buttons.css', './store-orders.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MyOrders {
  private readonly account = inject(STORE_ACCOUNT);
  private readonly alerts = inject(AlertService);
  /** El número del pedido recién hecho, para decirlo. */
  readonly placed = input<string | null>(null);
  /** Cuántos pedidos anunció el API: tantas filas se dibujan mientras llegan, y con cero se dice ya. `null` si no lo dijo. */
  readonly expected = input<number | null>(null);
  protected readonly pendingRows = computed(() => Array.from({ length: Math.min(this.expected() ?? 0, 10) }, (_, index) => ({ id: 'pendiente-' + index, number: 10, createdAt: '2026-01-01T12:00:00Z', total: 250, status: 'approved', cancelReason: null, items: [] }) as unknown as Order));
  protected readonly list = signal<readonly Order[] | null>(null);
  protected readonly banks = signal<readonly BankAccount[]>([]);
  protected readonly failed = signal(false);
  protected readonly busy = signal('');
  protected readonly confirming = signal('');
  protected readonly error = signal('');
  protected readonly sized = inject(STORE_IMAGE);
  protected readonly price = formatStorePrice;
  protected readonly status = STATUS;
  protected readonly cancelled = CANCELLED;

  protected readonly columns: SaTableColumn[] = [
    { field: 'number', header: 'Pedido' },
    { field: 'items', header: 'Productos' },
    { field: 'total', header: 'Total' },
    { field: 'status', header: 'Estado' },
  ];
  protected readonly rows = computed(() => [...(this.list() ?? [])]);
  private latest = 0;
  /** La dirección de cada comprobante enviado, por su ruta. */
  protected readonly receipts = signal<Readonly<Record<string, string>>>({});
  private readonly table = viewChild(SaTable);
  /** Los que ya se abrieron solos: lo que la persona cierre se queda cerrado. */
  private readonly opened = new Set<string>();

  protected readonly asOrder = (row: unknown): Order => row as Order;

  constructor() {
    void this.load();
    // Cada enlace al comprobante dura diez minutos: se vuelve a firmar antes.
    const renew = setInterval(() => void this.readReceipts(this.list() ?? [], true), 9 * 60 * 1000);
    inject(DestroyRef).onDestroy(() => clearInterval(renew));
    // Lo que apruebe o rechace la tienda aparece sin recargar.
    inject(DestroyRef).onDestroy(this.account.watch(() => void this.load()));
    // Se abren solos los que piden algo y el recién hecho.
    effect(() => {
      const table = this.table();
      const list = this.list();
      if (!table || !list) return;
      untracked(() => {
        for (const order of list) {
          if (this.opened.has(order.id) || (order.status === 'approved' || order.status === 'cancelled') && String(order.number) !== this.placed()) continue;
          this.opened.add(order.id);
          if (!table.isExpanded(order)) table.toggleExpand(order);
        }
      });
    });
  }

  private async readReceipts(orders: readonly Order[], renew = false): Promise<void> {
    for (const path of orders.map((order) => order.receiptPath)) {
      if (!path || (!renew && this.receipts()[path])) continue;
      const url = await this.account.receiptUrl(path).catch(() => '');
      if (url) this.receipts.update((known) => ({ ...known, [path]: url }));
    }
  }

  /** El pedido recién hecho sigue sin comprobante. */
  protected readonly unpaid = computed(() => !!this.list()?.some((order) => String(order.number) === this.placed() && order.status === 'pending'));

  protected waiting(order: Order): boolean {
    return order.status === 'pending' || order.status === 'rejected';
  }

  protected async load(): Promise<void> {
    const request = ++this.latest;
    this.failed.set(false);
    try {
      const { orders, bankAccounts } = await this.account.mine();
      if (request !== this.latest) return;
      this.list.set(orders);
      this.banks.set(bankAccounts);
      void this.readReceipts(orders);
    } catch {
      // Una relectura que falla deja en pantalla lo que ya había.
      if (request === this.latest && !this.list()) this.failed.set(true);
    }
  }

  protected async upload(order: Order, event: Event): Promise<void> {
    const field = event.target as HTMLInputElement;
    const file = field.files?.[0];
    if (!file) return;
    await this.change(order, () => this.account.uploadReceipt(order.id, file), 'Comprobante enviado');
    field.value = '';
  }

  protected async cancel(order: Order): Promise<void> {
    await this.change(order, () => this.account.cancel(order.id), 'Pedido cancelado');
    this.confirming.set('');
  }

  private async change(order: Order, action: () => Promise<Order>, done: string): Promise<void> {
    if (this.busy()) return;
    this.busy.set(order.id);
    this.error.set('');
    try {
      const changed = await action();
      this.list.update((list) => list?.map((entry) => (entry.id === changed.id ? changed : entry)) ?? null);
      void this.readReceipts([changed]);
      this.alerts.showSuccess(done, `Pedido #${changed.number}`);
    } catch (error) {
      this.error.set(error instanceof Error ? error.message : 'No se pudo completar.');
      this.alerts.showError('No se pudo completar', this.error());
    } finally {
      this.busy.set('');
    }
  }
}
