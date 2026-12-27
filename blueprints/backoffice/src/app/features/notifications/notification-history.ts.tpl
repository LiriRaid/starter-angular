import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, effect, inject, signal, untracked } from '@angular/core';

import { SkeletonRowsService } from '@shared/services/skeleton-rows.service';
import { SaButton, SaIcon, SaTable, SaTabs, SaTooltip, type SaTab } from '@shared/components';
import type { SaTableColumn } from '@shared/components/sa-table/sa-table';
import { PendingService, noticeIcon, type PendingItem } from '@shared/inbox/pending.service';

/** Con qué pestaña se ve cada clase de aviso. */
const GROUPS: Record<PendingItem['kind'], string> = { order: 'order', message: 'message', chat: 'message', mention: 'mention', 'mail-mention': 'mention', like: 'like', session: 'session' };

type Notice = PendingItem & { readonly id: string };

/** Los avisos de la campana en una tabla: la semana entera, atendidos o no, y filtrada por clase. */
@Component({
  selector: '__PREFIX__-notification-history',
  imports: [DatePipe, SaButton, SaIcon, SaTable, SaTabs, SaTooltip],
  template: `
    <section class="flex min-w-0 flex-col gap-3" aria-labelledby="history-title">
      <div>
        <h2 id="history-title" class="text-body-2-bold text-(--app-text-color)">Historial de avisos</h2>
        <p class="text-caption-2-regular text-(--app-text-muted)">Lo llegado en los últimos 7 días, atendido o no (hasta 60), y lo pendiente más reciente.</p>
      </div>

      <sa-tabs [tabs]="tabs" [active]="filter()" (activeChange)="show($event)" ariaLabel="Tipo de aviso" />

      @if (pending.historyState() === 'failed') {
        <div class="flex flex-wrap items-center gap-3 text-(--app-error-color)" role="alert">
          <span class="text-caption-1-regular">No se pudieron cargar los avisos.</span>
          <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="pending.refresh()" />
        </div>
      }

      <ng-template #noticeCell let-row>
        <div class="flex min-w-0 items-center gap-3">
          <span class="flex size-10 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-(--app-badge-soft-bg) text-(--app-badge-soft-text)" data-sk-dynamic data-sk-box>
            @if (row.image) {
              <img class="size-full object-cover" [src]="row.image" alt="" />
            } @else {
              <sa-icon [name]="icon(row.kind)" size="20" />
            }
          </span>
          <span class="min-w-0 text-caption-1-semibold wrap-break-word" data-sk-dynamic>{{ row.title }}</span>
        </div>
      </ng-template>
      <ng-template #detailCell let-row>
        <span class="wrap-break-word" data-sk-dynamic>{{ row.detail }}</span>
        @if (row.kind === 'like') {
          <span class="ml-2 inline-flex items-center gap-1 text-caption-1-bold" data-likes [attr.aria-label]="row.likes + ' me gusta'"><sa-icon class="text-rose-500" name="Heart" size="14" filled />{{ row.likes }}</span>
        }
      </ng-template>
      <ng-template #atCell let-row><span class="whitespace-nowrap" data-sk-dynamic>{{ row.at | date: 'd/M, h:mm a' }}</span></ng-template>
      <ng-template #openCell let-row>
        <!-- Los «me gusta» se ven en esta misma página: no hay a dónde ir. -->
        @if (row.kind !== 'like') {
          <sa-button data-sk-dynamic data-sk-round variant="outlined" rounded="full" size="small" icon="ArrowRight" iconSize="16" saTooltip="Abrir" [ariaLabel]="'Abrir ' + row.title" (onClick)="pending.open(row)" />
        } @else {
          <span class="text-(--app-text-subtle)">—</span>
        }
      </ng-template>

      <sa-table
        [value]="rows()"
        [columns]="columns"
        dataKey="id"
        itemLabel="avisos"
        [cellTemplates]="{ title: noticeCell, detail: detailCell, at: atCell, open: openCell }"
        [loading]="loading()"
        [skeletonPendingRows]="pendingRows()"
        [pageReset]="pageReset()"
        tableMinWidth="44rem"
        [emptyMessage]="empty()"
      />
    </section>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class NotificationHistory {
  protected readonly pending = inject(PendingService);
  private readonly skeleton = inject(SkeletonRowsService);
  protected readonly icon = noticeIcon;
  protected readonly tabs: readonly SaTab[] = [
    { id: 'all', label: 'Todos' },
    { id: 'order', label: 'Pedidos' },
    { id: 'message', label: 'Mensajes' },
    { id: 'mention', label: 'Menciones' },
    { id: 'like', label: 'Me gusta' },
    { id: 'session', label: 'Sesiones' },
  ];
  protected readonly columns: SaTableColumn[] = [
    { field: 'title', header: 'Aviso', width: '18rem' },
    { field: 'detail', header: 'Detalle', width: '20rem' },
    { field: 'at', header: 'Fecha', width: '9rem' },
    { field: 'open', header: 'Abrir', width: '5rem' },
  ];
  protected readonly filter = signal('all');
  protected readonly pageReset = signal(0);
  protected readonly loading = computed(() => this.pending.historyState() === 'loading');
  protected readonly rows = computed<Notice[]>(() => {
    const filter = this.filter();
    return this.pending
      .history()
      .filter((item) => filter === 'all' || GROUPS[item.kind] === filter)
      .map((item) => ({ ...item, id: `${item.kind}|${item.key}|${item.title}|${item.at}` }));
  });
  /** Solo las filas que anunció el API. */
  protected readonly pendingRows = computed<Notice[]>(() =>
    this.skeleton.pending('notifications', 'history', { title: 'Pedido nuevo #1001', detail: 'Nombre y apellido · $100' }, 0).map((row) => ({ ...row, kind: 'order', key: row.id, at: '2026-01-01' })),
  );
  protected readonly empty = computed(() => {
    if (this.pending.historyState() === 'failed') return 'No se pudieron cargar los avisos.';
    // Si el API anunció que no hay, se dice ya, como en las demás listas de la página.
    if (this.loading() && this.skeleton.count('notifications', 'history') !== 0) return 'Cargando avisos…';
    return this.filter() === 'all' ? 'Sin avisos en los últimos 7 días.' : 'No hay avisos de este tipo.';
  });

  constructor() {
    effect(() => {
      if (this.pending.historyState() !== 'ready') return;
      const seen = this.pending.history().map(({ title, detail }) => ({ title, detail }));
      untracked(() => this.skeleton.learn('notifications', { history: seen }));
    });
  }

  protected show(filter: string): void {
    this.filter.set(filter);
    this.pageReset.update((value) => value + 1);
  }
}
