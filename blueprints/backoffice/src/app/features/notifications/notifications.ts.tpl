import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, computed, effect, inject, signal, untracked } from '@angular/core';
import { RouterLink } from '@angular/router';

import { PendingService, noticeIcon } from '@shared/inbox/pending.service';
import { OrdersService, type AdminOrder, type Popularity } from '@shared/orders/orders.service';
import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaButton, SaIcon } from '@shared/components';
import { SaKpiGrid, type SaKpi } from '@shared/components/sa-kpi-grid/sa-kpi-grid';
import { SaPageHero } from '@shared/components/sa-page-hero/sa-page-hero';
import { SaSkeletonRegion } from '@shared/components/sa-skeleton-region/sa-skeleton-region';
import { formatPrice } from '@shared/utils/format-price';
import { NotificationHistory } from './notification-history';

/** Lo que espera al administrador: los comprobantes por revisar, al momento, y los productos que más gustan. */
@Component({
  selector: '__PREFIX__-notifications',
  imports: [DatePipe, NotificationHistory, RouterLink, SaButton, SaIcon, SaKpiGrid, SaPageHero, SaSkeletonRegion],
  templateUrl: './notifications.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Notifications {
  private readonly orders = inject(OrdersService);
  private readonly pendingWork = inject(PendingService);
  /** Los correos sin leer, los mismos de la campana. */
  protected readonly unread = computed(() => this.pendingWork.items().filter((item) => item.kind !== 'order' && item.kind !== 'session'));
  /** Los pedidos recién hechos que todavía no traen comprobante. */
  protected readonly placed = computed(() => this.pendingWork.items().filter((item) => item.status === 'pending'));
  protected readonly price = formatPrice;
  protected readonly icon = noticeIcon;
  protected readonly waiting = signal<readonly AdminOrder[] | null>(null);
  protected readonly popular = signal<Popularity | null>(null);
  protected readonly error = signal('');
  protected readonly periods = [
    { key: 'today', title: 'Más gustadas hoy', empty: 'Todavía no hay me gusta hoy.' },
    { key: 'week', title: 'Más gustadas en la semana', empty: 'Todavía no hay me gusta esta semana.' },
  ] as const;

  private readonly skeleton = inject(SkeletonRowsService);
  /** Cuántos esperan y cuánto suman, contando los que no caben en la lista. */
  private readonly totals = signal<{ readonly waiting: number; readonly amount: number } | null>(null);
  /** Mientras no llega la lista (y sin fallo), las filas que anunció el API. */
  protected readonly loadingWaiting = computed(() => this.waiting() === null && !this.error());
  protected readonly loadingPopular = computed(() => this.popular() === null && !this.error());
  protected readonly rows = computed<readonly AdminOrder[]>(
    () => this.waiting() ?? (this.error() ? [] : this.skeleton.pending('notifications', 'waiting', { number: '1001', name: 'Nombre y apellido', total: 0, uploadedAt: 0 }, 0).map((row) => ({ id: row.id, number: row.number, name: row.name, total: row.total, receiptUploadedAt: row.uploadedAt ? new Date(row.uploadedAt).toISOString() : null }) as unknown as AdminOrder)),
  );
  protected readonly liked = computed<Popularity>(() => {
    // Sin que el API las anuncie no se dibuja ninguna fila: puede que no haya me gusta.
    const pending = (list: 'today' | 'week') => this.skeleton.pending('notifications', list, { name: 'Nombre del producto', likes: 0 }, 0).map((row) => ({ productId: row.id, name: row.name, image: '', likes: row.likes }));
    return this.popular() ?? (this.error() ? { today: [], week: [] } : { today: pending('today'), week: pending('week') });
  });
  protected readonly kpis = computed<readonly SaKpi[]>(() => {
    const figures = this.figures();
    return [
      { label: 'Por revisar', value: figures?.waiting ?? '—', meta: 'Comprobantes en espera', icon: 'Bell' },
      { label: 'Monto en espera', value: figures ? this.price(figures.amount) : '—', meta: 'Por aprobar', icon: 'Receipt' },
      { label: 'Más gustada hoy', value: figures?.today ?? '—', meta: figures?.todayName || 'Sin me gusta todavía', icon: 'Heart', live: true },
      { label: 'Más gustada en la semana', value: figures?.week ?? '—', meta: figures?.weekName || 'Sin me gusta todavía', icon: 'Star', live: true },
    ];
  });

  /** Se dice «no hay» cuando ya se sabe: porque llegó la lista o porque el API anunció cero. */
  protected knownEmpty(list: 'today' | 'week'): boolean {
    return !this.loadingPopular() || this.skeleton.count('notifications', list) === 0;
  }

  protected noneWaiting(): boolean {
    return !this.loadingWaiting() || this.skeleton.count('notifications', 'waiting') === 0;
  }

  private figures() {
    const totals = this.totals();
    const popular = this.popular();
    const sample = { waiting: 0, amount: 0, today: 0, todayName: 'Nombre del producto', week: 0, weekName: 'Nombre del producto' };
    if (!totals || !popular) return this.error() ? null : this.skeleton.figures('notifications', sample);
    return { ...totals, today: popular.today[0]?.likes ?? 0, todayName: popular.today[0]?.name ?? '', week: popular.week[0]?.likes ?? 0, weekName: popular.week[0]?.name ?? '' };
  }

  constructor() {
    // Con la página delante, lo que llega ya está visto; en una pestaña oculta nadie lo ha mirado.
    const see = (): void => {
      if (document.visibilityState === 'visible' && this.pendingWork.total()) void this.pendingWork.markSeen();
    };
    effect(() => {
      if (this.pendingWork.total()) untracked(see);
    });
    document.addEventListener('visibilitychange', see);
    inject(DestroyRef).onDestroy(() => document.removeEventListener('visibilitychange', see));
    void this.load();
    // Un comprobante nuevo solo cambia lo que espera revisión.
    // Si la popularidad no llegó a cargarse, se pide todo otra vez y su aviso no desaparece sin más.
    inject(DestroyRef).onDestroy(this.orders.watchReceipts(() => void (this.popular() ? this.read(() => this.loadWaiting()) : this.load())));
  }

  protected load(): Promise<void> {
    return this.read(() => Promise.all([this.loadWaiting(), this.orders.popularity().then((popularity) => {
      this.popular.set(popularity);
      const seen = (list: Popularity['today']) => list.map(({ name, likes }) => ({ name, likes }));
      this.skeleton.learn('notifications', { today: seen(popularity.today), week: seen(popularity.week) });
      const figures = this.figures();
      if (figures) this.skeleton.learn('notifications', { summary: [figures] });
    })]));
  }

  private async loadWaiting(): Promise<void> {
    const page = await this.orders.list('review', 0);
    this.waiting.set(page.items);
    this.totals.set({ waiting: page.total, amount: page.summary?.reviewAmount ?? page.items.reduce((sum, order) => sum + order.total, 0) });
    this.skeleton.learn('notifications', { waiting: page.items.map((order) => ({ number: String(order.number), name: order.name, total: order.total, uploadedAt: Date.parse(order.receiptUploadedAt ?? '') || 0 })) });
  }

  private async read(load: () => Promise<unknown>): Promise<void> {
    this.error.set('');
    try {
      await load();
    } catch (failure) {
      this.error.set(failure instanceof Error ? failure.message : 'No se pudieron cargar las notificaciones.');
    }
  }
}
