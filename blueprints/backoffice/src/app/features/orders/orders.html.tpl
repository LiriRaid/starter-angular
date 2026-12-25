<section class="flex min-w-0 flex-col gap-5">
  <sa-page-hero eyebrow="Administración" heading="Órdenes" description="Revisa cada comprobante de transferencia y aprueba, rechaza o cancela el pedido.">
    <sa-kpi-grid [items]="kpis()" [loading]="loadingSummary()" />
  </sa-page-hero>

  <section class="admin-toolbar flex flex-col gap-3" aria-labelledby="orders-filters">
    <h2 id="orders-filters" class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Control de órdenes</h2>
    <div class="flex flex-wrap gap-2" role="group" aria-label="Filtrar por estado">
      @for (option of filters; track option.status) {
        <sa-button size="xsmall" [variant]="status() === option.status ? undefined : 'outlined'" [label]="option.label" [ariaPressed]="status() === option.status" (onClick)="filter(option.status)" />
      }
    </div>
  </section>

  @if (error()) {
    <div class="flex flex-wrap items-center gap-3 text-(--app-error-color)" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span>
      <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }

  <ng-template #numberCell let-row><span data-sk-dynamic>#{{ row.number }}</span></ng-template>
  <ng-template #nameCell let-row>
    <div class="flex min-w-0 flex-col">
      <span class="truncate text-caption-1-semibold" data-sk-dynamic>{{ row.name }}</span>
      <span class="truncate text-caption-2-regular text-(--app-text-muted)" data-sk-dynamic>{{ asOrder(row).channel === 'store' ? 'Cobrada en persona' : row.email }}</span>
    </div>
  </ng-template>
  <ng-template #totalCell let-row><span data-sk-dynamic>{{ price(row.total) }}</span></ng-template>
  <ng-template #statusCell let-row><span class="inline-block rounded-full px-2.5 py-0.5 text-caption-2-bold" [class]="chip[asOrder(row).status]" [attr.data-status]="asOrder(row).status" data-sk-dynamic>{{ statusNames[asOrder(row).status] }}</span></ng-template>
  <ng-template #dateCell let-row><span data-sk-dynamic>{{ row.createdAt | date: 'd/M/y, h:mm a' }}</span></ng-template>
  <ng-template #actionsCell let-row>
    <sa-button data-sk-dynamic data-sk-round size="small" variant="outlined" rounded="full" icon="Eye" [ariaLabel]="'Ver el pedido #' + row.number" saTooltip="Ver" (onClick)="open(row)" />
  </ng-template>

  <sa-table
    [value]="rows()"
    [columns]="columns"
    dataKey="id"
    itemLabel="órdenes"
    [cellTemplates]="{ number: numberCell, name: nameCell, total: totalCell, status: statusCell, createdAt: dateCell, actions: actionsCell }"
    [loading]="loading()"
    [skeletonPendingRows]="pendingRows()"
    [rows]="pageSize"
    [rowsPerPageOptions]="[pageSize]"
    [lazy]="true"
    [lazyTotalRecords]="total()"
    [pageReset]="reset()"
    (pageChange)="goTo($event.page - 1)"
    tableMinWidth="48rem"
    emptyMessage="No hay órdenes con este estado."
  />

  <sa-modal [(visible)]="detailOpen" [title]="'Pedido #' + (selected()?.number ?? '')" titleIcon="Receipt" [draggable]="false" [showFooter]="true" width="min(84rem, calc(100vw - 2rem))">
    @if (selected(); as order) {
      <div class="grid min-w-0 grid-cols-1 gap-10" [class.lg:grid-cols-2]="order.receiptPath">
      <div class="flex min-w-0 flex-col gap-6">
        <p class="flex flex-wrap items-center gap-3 text-body-1-bold text-(--app-text-color)">
          <span class="inline-block rounded-full px-3 py-1 text-caption-2-bold" [class]="chip[order.status]" [attr.data-status]="order.status">{{ statusNames[order.status] }}</span>
          {{ price(order.total) }}
          @let cost = order.shippingCost ?? null;
          @if (cost !== null) {
            <span class="text-caption-1-regular text-(--app-text-muted)">+ envío {{ price(cost) }} = {{ price(order.total + cost) }}</span>
          } @else {
            <span class="text-caption-1-regular text-(--app-text-muted)">(envío aparte)</span>
          }
        </p>

        @if (order.channel === 'store') {
          <p class="text-caption-1-regular text-(--app-text-muted)">Venta hecha en la tienda, en persona.</p>
        } @else {
        <section class="flex flex-col gap-2 rounded-xl border border-(--app-border-color) p-4" aria-label="Cliente">
          <h3 class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Cliente</h3>
          <dl class="grid grid-cols-[7rem_minmax(0,1fr)] gap-x-3 gap-y-2 text-caption-1-regular text-(--app-text-color)">
            <dt class="text-(--app-text-muted)">Nombre</dt>
            <dd class="min-w-0">{{ order.name }}</dd>
            <dt class="text-(--app-text-muted)">Teléfono</dt>
            <dd class="flex items-center gap-2">
              <svg class="h-3.5 w-5 shrink-0 rounded-sm" aria-hidden="true"><use [attr.href]="'assets/flags-sprite.svg#fi-' + dialed(order.phone).iso2" /></svg>
              {{ dialed(order.phone).text }}
            </dd>
            <dt class="text-(--app-text-muted)">Correo</dt>
            <dd class="min-w-0 break-words">{{ order.email }}</dd>
          </dl>
        </section>

        <section class="flex flex-col gap-2 rounded-xl border border-(--app-border-color) p-4" aria-label="Entrega">
          <h3 class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Entrega</h3>
          <dl class="grid grid-cols-[7rem_minmax(0,1fr)] gap-x-3 gap-y-2 text-caption-1-regular text-(--app-text-color)">
            <dt class="text-(--app-text-muted)">Dirección</dt>
            <dd class="min-w-0 break-words">{{ order.address }}</dd>
            <dt class="text-(--app-text-muted)">Ciudad</dt>
            <dd>{{ order.city }}</dd>
            <dt class="text-(--app-text-muted)">Departamento</dt>
            <dd>{{ order.region }}</dd>
          </dl>
        </section>
        }

        <section class="flex flex-col gap-3 rounded-xl border border-(--app-border-color) p-4" aria-label="Productos">
          <h3 class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Productos</h3>
          <ul class="flex flex-col gap-3">
            @for (item of order.items; track $index) {
              <li class="flex items-center gap-4 text-caption-1-regular text-(--app-text-color)">
                @if (item.image) {
                  <img class="h-20 w-16 shrink-0 rounded-lg object-cover" [src]="thumb(item.image)" alt="" loading="lazy" />
                }
                <span class="min-w-0 flex-1">{{ item.name }}<span class="block text-(--app-text-muted)">Variante {{ item.size }} · {{ item.quantity }} ×</span></span>
                <span class="whitespace-nowrap">{{ price(item.unitPrice * item.quantity) }}</span>
              </li>
            }
          </ul>
        </section>

        @if (order.channel !== 'store' && order.status !== 'cancelled' && canManage()) {
          <section class="flex flex-col gap-3 rounded-xl border border-(--app-border-color) p-4" aria-label="Envío">
            <h3 class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">Envío</h3>
            <div class="flex flex-wrap items-center gap-3">
              <sa-input class="w-44" inputId="order-shipping" [label]="'Costo de envío (' + currency + ')'" type="number" variant="on" [value]="shipping()" (valueChange)="shipping.set($event)" />
              <sa-button size="small" icon="Truck" label="Guardar y avisar" [loading]="saving()" [disabled]="shippingAmount() === null || shippingAmount() === order.shippingCost" (onClick)="saveShipping()" />
            </div>
            <p class="text-caption-2-regular text-(--app-text-muted)">El cliente recibe un correo con el monto y lo ve en «Mis pedidos».</p>
          </section>
        }

        @if (order.rejectionReason) {
          <p class="text-caption-1-regular text-(--app-text-muted)">Motivo del rechazo: {{ order.rejectionReason }}</p>
        }
        @if (canManage() && order.status === 'review') {
          <sa-textarea inputId="order-reason" label="Motivo si lo rechazas (el cliente lo lee)" variant="on" [rows]="3" [maxlength]="300" [value]="reason()" (valueChange)="reason.set($event)" />
        }
        @if (confirmingCancel()) {
          <p class="text-caption-1-regular text-(--app-error-color)" role="alert">{{ order.channel === 'store' ? '¿Anular esta venta? El producto vuelve al inventario.' : '¿Cancelar este pedido? Las prendas vuelven al stock y el cliente recibe un correo.' }}</p>
        }
      </div>
      @if (order.receiptPath) {
      <div class="flex min-w-0 flex-col gap-2">
        @if (receipt()) {
          @if (receiptIsPdf()) {
            <a class="text-caption-1-semibold text-(--sa-primary-color) underline" [href]="receipt()" target="_blank" rel="noopener">Abrir el comprobante (PDF)</a>
          } @else {
            <a [href]="receipt()" target="_blank" rel="noopener">
              <img class="max-h-[70vh] w-full rounded-xl border border-(--app-border-color) object-contain" [src]="receipt()" alt="Comprobante" />
            </a>
          }
        } @else if (order.receiptPath && receiptError()) {
          <div class="flex flex-wrap items-center gap-2 text-caption-1-regular text-(--app-error-color)" role="alert">
            <span>{{ receiptError() }}</span>
            <sa-button size="small" variant="outlined" label="Reintentar" (onClick)="readReceipt(order.receiptPath)" />
          </div>
        } @else if (order.receiptPath) {
          <p class="text-caption-1-regular text-(--app-text-muted)" role="status">Cargando el comprobante…</p>
        }
      </div>
      }
      </div>
    }
    <div modal-footer class="flex w-full flex-wrap items-center justify-end gap-2">
      @if (canManage() && selected()?.status !== 'cancelled') {
        @if (confirmingCancel()) {
          <sa-button size="small" variant="outlined" icon="X" label="No" (onClick)="confirmingCancel.set(false)" />
          <sa-button size="small" severity="danger" icon="Trash2" [label]="selected()?.channel === 'store' ? 'Sí, anular' : 'Sí, cancelar'" [loading]="saving()" (onClick)="cancel()" />
        } @else {
          <span class="mr-auto"><sa-button size="small" variant="text" severity="danger" [label]="selected()?.channel === 'store' ? 'Anular venta' : 'Cancelar pedido'" [disabled]="saving()" (onClick)="confirmingCancel.set(true)" /></span>
          @if (selected()?.status === 'review') {
            <sa-button size="small" variant="outlined" icon="X" label="Rechazar" [disabled]="saving()" (onClick)="review(false)" />
            <sa-button size="small" icon="Check" label="Aprobar" [loading]="saving()" [disabled]="!!receiptError()" (onClick)="review(true)" />
          }
        }
      }
    </div>
  </sa-modal>
</section>
