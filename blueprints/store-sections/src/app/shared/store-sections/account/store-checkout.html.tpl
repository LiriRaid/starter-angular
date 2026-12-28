<div class="checkout-page">
  <h1 class="store-heading">Confirmar pedido</h1>

  @if (account.customer() === undefined) {
    <p role="status" class="checkout-muted">Cargando…</p>
  } @else if (!account.cart.count()) {
    <p class="checkout-muted">Tu carrito está vacío.</p>
    <sa-button class="checkout-leave" icon="ArrowLeft" label="Volver a la tienda" styleClass="store-filled" (onClick)="account.go('/home')" />
  } @else if (!account.customer()) {
    <div class="checkout-card">
      <p>Para hacer el pedido entra a tu cuenta. Tu carrito se queda como está.</p>
      <sa-button class="checkout-signin" icon="User" label="Entrar y continuar" styleClass="store-filled w-full" (onClick)="signIn()" />
    </div>
  } @else {
    <div class="checkout-columns">
      <section class="checkout-card" aria-label="Lo que llevas">
        <h2 class="store-heading">Tu pedido</h2>
        <ul class="checkout-items" aria-label="Productos">
          @for (item of account.cart.items(); track item.id) {
            <li class="checkout-item">
              @if (item.image) {
                <img class="checkout-photo" [src]="sized(item.image, 128)" alt="" width="64" height="80" loading="lazy" />
              }
              <span class="checkout-item-text">
                <span>{{ item.quantity }} × {{ item.name }} · Variante {{ item.size }}</span>
                @if (item.problem) {
                  <span class="checkout-problem">{{ item.problem }}</span>
                }
              </span>
              <span class="checkout-price">{{ price(item.price * item.quantity) }}</span>
            </li>
          }
        </ul>
        <p class="checkout-line checkout-total"><span>Total</span><strong>{{ price(account.cart.total()) }}</strong></p>
        <!-- El pago de ejemplo es por transferencia con comprobante, el que revisa Órdenes en el panel. Cambia estos textos (y el puerto de la cuenta) por tu forma de cobro. -->
        <p class="checkout-muted">El envío se cobra aparte. Se paga por transferencia.</p>
        <sa-button class="checkout-change" icon="ShoppingCart" label="Cambiar el carrito" styleClass="store-filled" (onClick)="account.cart.open()" />
      </section>

      <div class="checkout-delivery">
        <__PREFIX__-address-book [pick]="true" [accountName]="account.customer()!.name ?? ''" />
        <p class="checkout-muted">Al confirmar apartamos tus productos. Tienes 24 horas para subir el comprobante; si no, el pedido se cancela.</p>
        <sa-button type="button" label="Realizar pedido" styleClass="store-button w-full" [loading]="busy()" [disabled]="!account.cart.ready()" (onClick)="confirm()" />
      </div>
    </div>
  }

  <p class="checkout-error" role="alert">{{ error() }}</p>
</div>
