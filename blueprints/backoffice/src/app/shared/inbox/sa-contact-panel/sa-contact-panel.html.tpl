<div class="contact-stack" [saSkeletonRegion]="loading()">
  @if (loading()) {
    <section class="contact-card contact-waiting text-caption-1-regular" data-kind="customer" aria-hidden="true">
      <p class="contact-waiting-title"><sa-icon name="Clock" size="14" /><span data-sk-dynamic>Esperando tu respuesta</span></p>
      <strong class="contact-waiting-time"><span data-sk-dynamic>0 h 00 min 00 s</span></strong>
      <span class="contact-waiting-caption text-caption-2-regular"><span data-sk-dynamic>desde el último mensaje</span></span>
    </section>
  } @else if (banner(); as wait) {
    <section class="contact-card contact-waiting text-caption-1-regular" [attr.data-kind]="wait.kind" role="status" aria-live="off">
      <p class="contact-waiting-title"><sa-icon name="Clock" size="14" />{{ wait.title }}</p>
      <strong class="contact-waiting-time">{{ wait.elapsed }}</strong>
      <span class="contact-waiting-caption text-caption-2-regular">{{ wait.caption }}</span>
    </section>
  }

  <section class="contact-card contact-head text-caption-1-regular">
    @if (drag.orderChanged()) {
      <button sa-button type="button" class="contact-reset" aria-label="Restablecer el orden de las tarjetas" title="Restablecer orden" (click)="drag.reset()" saTooltip="Restablecer el orden de las tarjetas">
        <sa-icon name="CornerUpLeft" size="14" />
      </button>
    }
    <span class="contact-face" data-sk-dynamic data-sk-box>
      <sa-avatar shape="rounded" [size]="64" [imageUrl]="photo() ?? null" [alt]="name()" [label]="initials(name())" [background]="color(name())" />
    </span>
    <p class="contact-name text-body-2-bold"><span data-sk-dynamic>{{ name() }}</span></p>
    <span class="contact-channel text-caption-2-regular" [class.is-mail]="channel() === 'mail'" data-sk-dynamic data-sk-box="pill"><sa-icon [name]="channel() === 'mail' ? 'Mail' : 'MessagesSquare'" size="12" />{{ channelLabel() }}</span>
  </section>

  @for (card of drag.order(); track card) {
    <section
      class="contact-card contact-card--draggable text-caption-1-regular"
      data-drag-ghost
      [attr.draggable]="drag.armedId() === card"
      [class.is-dragging]="drag.draggingId() === card"
      [class.drop-before]="drag.dragOverId() === card && drag.dragOverPosition() === 'before'"
      [class.drop-after]="drag.dragOverId() === card && drag.dragOverPosition() === 'after'"
      (dragstart)="drag.onDragStart(card, $event)"
      (dragover)="drag.onDragOver(card, $event)"
      (dragleave)="drag.onDragLeave(card)"
      (drop)="drag.onDrop(card, $event)"
      (dragend)="drag.onDragEnd($event)"
    >
      <header class="contact-card-head">
        <button sa-button type="button" class="contact-grip" aria-label="Reordenar tarjeta (flechas arriba y abajo)" (mousedown)="drag.armHandle(card, $event)" (mouseup)="drag.disarm($event)" (keydown)="onGripKey(card, $event)" saTooltip="Reordenar tarjeta (flechas arriba y abajo)">
          <sa-icon name="GripVertical" size="14" />
        </button>
        @switch (card) {
          @case ('conversation') {
            <h3 class="contact-title text-caption-2-bold">Propiedades</h3>
          }
          @case ('contact') {
            <h3 class="contact-title text-caption-2-bold">Contacto</h3>
          }
          @case ('orders') {
            <h3 class="contact-title text-caption-2-bold">Pedidos</h3>
            <span class="contact-count text-caption-2-regular" data-sk-dynamic data-sk-box="pill">{{ loading() ? pendingOrders() : orders().length }}</span>
          }
        }
      </header>

      @switch (card) {
        @case ('conversation') {
          <dl class="contact-fields">
            @if (status(); as state) {
              <dt>Estado</dt>
              <dd><span class="contact-status text-caption-2-regular" [attr.data-tone]="state" data-sk-dynamic data-sk-box="pill">{{ statusLabels[state] }}</span></dd>
            }
            <dt>Canal</dt>
            <dd>{{ channelLabel() }}{{ code() ? ' · ' + code() : '' }}</dd>
            <dt>Abierta</dt>
            <dd><span data-sk-dynamic>{{ since() ? (since() | date: 'd/M/y, h:mm a') : '—' }}</span></dd>
            @if (answerable()) {
              <dt>Primera respuesta</dt>
              <dd><span data-sk-dynamic>{{ firstReply() ? (firstReply() | date: 'd/M/y, h:mm a') : 'Todavía no' }}</span></dd>
            }
            @if (messages() !== null) {
              <dt>Mensajes</dt>
              <dd><span data-sk-dynamic>{{ messages() }}</span></dd>
            }
          </dl>
        }
        @case ('contact') {
          <dl class="contact-fields">
            <dt>Teléfono</dt>
            <dd>
              <span data-sk-dynamic class="contact-phone">
                @if (dialed(); as phone) {
                  <svg class="contact-flag" aria-hidden="true"><use [attr.href]="'assets/flags-sprite.svg#fi-' + phone.iso2" /></svg>{{ phone.text }}
                } @else {
                  <span class="contact-missing">Sin registrar</span>
                }
              </span>
            </dd>
            <dt>Correo</dt>
            <dd>
              <span data-sk-dynamic>{{ email() }}</span>
              @if (verified() !== null) {
                <span class="contact-note" [class.is-unverified]="!verified()">{{ verified() ? 'Verificado: escribió con su cuenta.' : 'Sin verificar: lo escribió quien chatea.' }}</span>
              }
            </dd>
            <dt>Dirección</dt>
            <dd><span data-sk-dynamic [class.contact-missing]="!details()?.address">{{ details()?.address || 'Sin registrar' }}</span></dd>
            <dt>Ciudad y departamento</dt>
            <dd><span data-sk-dynamic [class.contact-missing]="!details()?.city">{{ details()?.city ? details()!.city + (details()!.region ? ', ' + details()!.region : '') : 'Sin registrar' }}</span></dd>
            <dt>Cliente desde</dt>
            <dd><span data-sk-dynamic [class.contact-missing]="!customerSince()">{{ customerSince() ? (customerSince() | date: 'd/M/y') : 'No tiene cuenta' }}</span></dd>
          </dl>
        }
        @case ('orders') {
          @if (loading()) {
            @for (row of pendingRows(); track row; let first = $first) {
              <div class="contact-order" data-sk-row>
                <span class="contact-order-icon"><sa-icon name="Receipt" size="14" /></span>
                <span class="contact-order-text"><span class="contact-order-number" data-sk-dynamic>Pedido #0000</span><span class="contact-note" data-sk-dynamic>000.00 · Hace 1 h</span></span>
                <span class="contact-order-chips">
                  @if (first) {
                    <span class="contact-order-chip is-current text-caption-2-bold" data-sk-dynamic data-sk-box="pill">Actual</span>
                  }
                  <span class="contact-order-chip text-caption-2-bold" data-sk-dynamic data-sk-box="pill">Por revisar</span>
                </span>
              </div>
            } @empty {
              <p class="contact-missing"><span data-sk-dynamic>Todavía no ha pedido.</span></p>
            }
          } @else {
            @for (order of orders(); track order.id; let first = $first) {
              <a class="contact-order" routerLink="/orders" [queryParams]="{ status: order.status, order: order.id }" [attr.aria-label]="'Abrir el pedido #' + order.number">
                <span class="contact-order-icon"><sa-icon name="Receipt" size="14" /></span>
                <span class="contact-order-text">
                  <span class="contact-order-number">Pedido #{{ order.number }}</span>
                  <span class="contact-note">{{ price(order.total) }}{{ order.createdAt ? ' · ' + ago(order.createdAt) : '' }}</span>
                </span>
                <span class="contact-order-chips">
                  @if (first) {
                    <span class="contact-order-chip is-current text-caption-2-bold">Actual</span>
                  }
                  <span class="contact-order-chip text-caption-2-bold" [attr.data-status]="order.status">{{ statusNames[order.status] }}</span>
                </span>
              </a>
            } @empty {
              <p class="contact-missing"><span data-sk-dynamic>Todavía no ha pedido.</span></p>
            }
            @if (spent()) {
              <p class="contact-note">Comprado y aprobado: {{ price(spent()) }}</p>
            }
          }
        }
      }
    </section>
  }
</div>
