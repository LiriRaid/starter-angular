<section class="flex min-w-0 flex-col gap-5">
  <sa-page-hero eyebrow="General" heading="Notificaciones" description="Los comprobantes que esperan revisión llegan aquí al momento.">
    <sa-kpi-grid [items]="kpis()" [loading]="loadingWaiting() || loadingPopular()" />
  </sa-page-hero>

  @if (error()) {
    <div class="flex flex-wrap items-center gap-3 text-(--app-error-color)" role="alert">
      <span class="text-caption-1-regular">{{ error() }}</span>
      <sa-button size="xsmall" variant="outlined" label="Reintentar" (onClick)="load()" />
    </div>
  }

  <section class="rounded-xl border border-(--app-border-color) p-4" aria-labelledby="waiting-title" data-waiting [saSkeletonRegion]="loadingWaiting()">
    <h2 id="waiting-title" class="text-body-2-bold text-(--app-text-color) mb-3">Comprobantes por revisar</h2>
    <ul class="flex flex-col divide-y divide-(--app-border-color)" aria-live="polite">
      @for (order of rows(); track order.id) {
        <li class="flex flex-wrap items-center gap-3 py-3" data-sk-row>
          <span class="flex size-10 shrink-0 items-center justify-center rounded-lg bg-(--app-badge-soft-bg) text-(--app-badge-soft-text)" data-sk-dynamic data-sk-box>
            <sa-icon name="Receipt" size="20" />
          </span>
          <div class="min-w-0 flex-1">
            <p class="text-caption-1-semibold text-(--app-text-color)"><span data-sk-dynamic>Pedido #{{ order.number }} · {{ price(order.total) }}</span></p>
            <p class="text-caption-2-regular text-(--app-text-muted)"><span data-sk-dynamic>{{ order.name }} subió su comprobante {{ order.receiptUploadedAt | date: 'd/M, h:mm a' }}</span></p>
          </div>
          <a class="text-caption-1-semibold text-(--sa-primary-color) underline" [routerLink]="['/orders']" [queryParams]="{ status: 'review', order: order.id }">Revisar</a>
        </li>
      } @empty {
        @if (noneWaiting()) {
          <li class="py-3 text-caption-1-regular text-(--app-text-muted)">No hay comprobantes por revisar.</li>
        }
      }
    </ul>
  </section>

  @if (placed().length) {
    <section class="rounded-xl border border-(--app-border-color) p-4" aria-labelledby="placed-title">
      <h2 id="placed-title" class="text-body-2-bold text-(--app-text-color) mb-3">Pedidos nuevos sin pagar</h2>
      <ul class="flex flex-col divide-y divide-(--app-border-color)">
        @for (item of placed(); track item.key) {
          <li class="flex flex-wrap items-center gap-3 py-3">
            <span class="flex size-10 shrink-0 items-center justify-center rounded-lg bg-(--app-badge-soft-bg) text-(--app-badge-soft-text)"><sa-icon name="Receipt" size="20" /></span>
            <div class="min-w-0 flex-1">
              <p class="truncate text-caption-1-semibold text-(--app-text-color)">{{ item.title }}</p>
              <p class="truncate text-caption-2-regular text-(--app-text-muted)">{{ item.detail }} · {{ item.at | date: 'd/M, h:mm a' }}</p>
            </div>
            <a class="text-caption-1-semibold text-(--sa-primary-color) underline" [routerLink]="['/orders']" [queryParams]="{ status: 'pending', order: item.key }">Ver</a>
          </li>
        }
      </ul>
    </section>
  }

  @if (unread().length) {
    <section class="rounded-xl border border-(--app-border-color) p-4" aria-labelledby="mail-title">
      <h2 id="mail-title" class="text-body-2-bold text-(--app-text-color) mb-3">Mensajes sin leer</h2>
      <ul class="flex flex-col divide-y divide-(--app-border-color)">
        @for (item of unread(); track item.key) {
          <li class="flex flex-wrap items-center gap-3 py-3">
            <span class="flex size-10 shrink-0 items-center justify-center rounded-lg bg-(--app-badge-soft-bg) text-(--app-badge-soft-text)"><sa-icon [name]="item.kind === 'chat' ? 'MessagesSquare' : item.kind === 'mention' || item.kind === 'mail-mention' ? 'AtSign' : 'Mail'" size="20" /></span>
            <div class="min-w-0 flex-1">
              <p class="truncate text-caption-1-semibold text-(--app-text-color)">{{ item.title }}</p>
              <p class="truncate text-caption-2-regular text-(--app-text-muted)">{{ item.detail }} · {{ item.at | date: 'd/M, h:mm a' }}</p>
            </div>
            <a class="text-caption-1-semibold text-(--sa-primary-color) underline" [routerLink]="[item.kind === 'message' || item.kind === 'mail-mention' ? '/mail' : '/conversations']" [queryParams]="item.kind === 'message' || item.kind === 'mail-mention' ? { thread: item.key } : { chat: item.key }">Leer</a>
          </li>
        }
      </ul>
    </section>
  }

  <div class="grid grid-cols-1 gap-4 md:grid-cols-2" data-popular [saSkeletonRegion]="loadingPopular()">
    @for (period of periods; track period.key) {
      <section class="min-w-0 rounded-xl border border-(--app-border-color) p-4" [attr.aria-label]="period.title">
        <h2 class="text-body-2-bold text-(--app-text-color) mb-3">{{ period.title }}</h2>
        <ol class="flex flex-col gap-2">
          @for (product of liked()[period.key]; track product.productId) {
            <li class="flex items-center gap-3" data-sk-row>
              <!-- El hueco de la foto está desde el principio: mientras carga se dibuja como su caja. -->
              <span class="block size-14 shrink-0 overflow-hidden rounded-lg bg-(--app-panel-muted-bg)" data-photo data-sk-dynamic data-sk-box>
                @if (product.image) {
                  <img class="size-full object-cover" [src]="product.image" alt="" />
                }
              </span>
              <span class="min-w-0 flex-1 truncate text-caption-1-semibold text-(--app-text-color)"><span data-sk-dynamic>{{ product.name }}</span></span>
              <span class="flex shrink-0 items-center gap-1 text-caption-1-bold text-(--app-text-color)" data-likes [attr.aria-label]="product.likes + ' me gusta'" data-sk-dynamic><sa-icon class="text-rose-500" name="Heart" size="18" filled />{{ product.likes }}</span>
            </li>
          } @empty {
            @if (knownEmpty(period.key)) {
              <li class="text-caption-1-regular text-(--app-text-muted)">{{ period.empty }}</li>
            }
          }
        </ol>
      </section>
    }
  </div>
</section>
