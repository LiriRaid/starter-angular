<h2 class="store-heading">Mis pedidos</h2>

@if (unpaid()) {
  <p class="orders-note" role="status">Recibimos tu pedido #{{ placed() }}. Haz la transferencia y sube aquí el comprobante.</p>
}

<ng-template #numberCell let-order>
  <span class="orders-number" data-sk-dynamic>Pedido #{{ order.number }}</span>
  <span class="orders-muted orders-date text-caption-1-regular" data-sk-dynamic>{{ order.createdAt | date: 'd/M/y, h:mm a' }}</span>
</ng-template>
<ng-template #itemsCell let-order>
  <span class="orders-thumbs">
    @if (!order.items.length) {
      <span class="orders-photo" data-sk-dynamic data-sk-box></span>
    }
    @for (item of order.items; track $index) {
      @if (item.image) {
        <img class="orders-photo" [src]="sized(item.image, 128)" [alt]="item.name" width="48" height="60" loading="lazy" />
      }
    }
  </span>
</ng-template>
<ng-template #totalCell let-order><strong class="orders-total" data-sk-dynamic>{{ price(order.total) }}</strong></ng-template>
<ng-template #statusCell let-order>
  <span class="orders-status text-caption-2-bold" [attr.data-status]="asOrder(order).status" data-sk-dynamic data-sk-box="pill">{{ status[asOrder(order).status] }}</span>
  @if (asOrder(order).status === 'cancelled' && asOrder(order).cancelReason) {
    <span class="orders-muted orders-date text-caption-1-regular">{{ cancelled[asOrder(order).cancelReason!] }}</span>
  }
</ng-template>

<ng-template #detail let-row>
  @let order = asOrder(row);
  <div class="orders-detail" [attr.aria-label]="'Pedido #' + order.number">
    <ul>
      @for (item of order.items; track $index) {
        <li class="orders-line">
          <span class="orders-garment">
            @if (item.image) {
              <img class="orders-photo" [src]="sized(item.image, 128)" alt="" width="48" height="60" loading="lazy" />
            }
            <span>{{ item.quantity }} × {{ item.name }} · Variante {{ item.size }}</span>
          </span>
          <span class="orders-total">{{ price(item.unitPrice * item.quantity) }}</span>
        </li>
      }
    </ul>
    @let shipping = order.shippingCost ?? null;
    <!-- Lo cancelado no lleva envío que pagar. -->
    @if (order.status !== 'cancelled') {
      @if (shipping === null) {
        <p class="orders-muted">El envío se cobra aparte.</p>
      } @else {
        <p class="orders-shipping">Envío: {{ price(shipping) }} · Total con envío: <strong>{{ price(order.total + shipping) }}</strong></p>
        @if (shipping > 0) {
          <p class="orders-muted">{{ banks().length ? 'Puedes transferir el envío a la cuenta o pagarlo al recibirlo.' : 'Puedes pagar el envío al recibirlo.' }}</p>
          <!-- Sin pagar, las cuentas ya salen más abajo. -->
          @if (!waiting(order) && banks().length) {
            <ul class="orders-banks">
              @for (account of banks(); track account.number) {
                <li>
                  <span class="orders-muted">{{ account.bank }} · {{ account.kind }}</span>
                  <strong class="orders-account">{{ account.number }}</strong>
                  <span>{{ account.holder }}</span>
                </li>
              }
            </ul>
          }
        }
      }
    }

    @if (order.status === 'rejected') {
      <p class="orders-note">No pudimos aprobar tu comprobante{{ order.rejectionReason ? ': ' + order.rejectionReason : '.' }}</p>
    }
    @if (order.status === 'review') {
      <p class="orders-muted">Estamos revisando tu comprobante. Te avisamos por correo.</p>
    }

    @if (order.receiptPath && receipts()[order.receiptPath]; as url) {
      <div class="orders-receipt">
        <span class="orders-muted">Tu comprobante</span>
        <a [href]="url" target="_blank" rel="noopener">
          @if (order.receiptPath.endsWith('.pdf')) {
            <span class="orders-link">Abrir el PDF que enviaste</span>
          } @else {
            <img [src]="url" alt="Tu comprobante" loading="lazy" />
          }
        </a>
      </div>
    }

    @if (waiting(order)) {
      <p>Sube tu comprobante antes del <strong>{{ order.expiresAt | date: 'd/M, h:mm a' }}</strong>.</p>
      <ul class="orders-banks">
        @for (account of banks(); track account.number) {
          <li>
            <span class="orders-muted">{{ account.bank }} · {{ account.kind }}</span>
            <strong class="orders-account">{{ account.number }}</strong>
            <span>{{ account.holder }}</span>
          </li>
        }
      </ul>
      <div class="orders-upload">
        <sa-icon name="Upload" size="26" />
        <p>Sube tu comprobante de pago: una foto o un PDF.</p>
        <input #receipt type="file" hidden accept="image/jpeg,image/png,image/webp,application/pdf" [disabled]="busy() !== ''" (change)="upload(order, $event)" />
        <sa-button type="button" icon="Upload" [label]="busy() === order.id ? 'Enviando…' : 'Subir comprobante'" styleClass="store-filled" [loading]="busy() === order.id" [disabled]="busy() !== ''" (onClick)="receipt.click()" />
      </div>
      @if (confirming() === order.id) {
        <p>¿Cancelar este pedido? Los productos vuelven a la tienda.</p>
        <div class="orders-actions">
          <sa-button type="button" variant="text" icon="X" label="Sí, cancelar" styleClass="store-danger orders-leave" [disabled]="busy() !== ''" (onClick)="cancel(order)" />
          <sa-button type="button" variant="outlined" label="No" styleClass="store-outlined" (onClick)="confirming.set('')" />
        </div>
      } @else {
        <sa-button type="button" variant="text" icon="X" label="Cancelar pedido" styleClass="store-danger orders-leave" (onClick)="confirming.set(order.id)" />
      }
    }
  </div>
</ng-template>

@if (failed()) {
  <p role="alert">No pudimos leer tus pedidos.</p>
  <button sa-button type="button" class="orders-link" (click)="load()">Reintentar</button>
} @else if (list()?.length === 0 || (!list() && expected() === 0)) {
  <p class="orders-muted">Todavía no tienes pedidos.</p>
} @else if (list() || expected()) {
  <!-- La misma tabla mientras llegan: sus filas son las que anunció el API y el skeleton va sobre ellas. -->
  <sa-table
    [value]="rows()"
    [columns]="columns"
    dataKey="id"
    itemLabel="pedidos"
    [cellTemplates]="{ number: numberCell, items: itemsCell, total: totalCell, status: statusCell }"
    [loading]="!list()"
    [skeletonPendingRows]="pendingRows()"
    [expandable]="true"
    [rowExpansionTemplate]="detail"
    expandButtonLabel="Ver el pedido"
    [paginator]="(list()?.length ?? 0) > 10"
    tableMinWidth="0"
  />
} @else {
  <p role="status" class="orders-loading">Cargando tus pedidos…</p>
}

<p class="orders-error" role="alert">{{ error() }}</p>
