import { ChangeDetectionStrategy, Component, computed, effect, inject, untracked } from '@angular/core';
import { Router } from '@angular/router';

import { CartService } from '@shared/cart/cart.service';
import { storeVariables } from '@shared/store-design/store-theme';
import { StorefrontService } from '@shared/storefront/storefront.service';
import { StoreCartDrawer } from '@shared/store-sections/store-cart-drawer';
import { StoreCartPanel } from '@shared/store-sections/store-cart-panel';
import { CartLinesService } from '@shared/cart/cart-lines.service';

/** El carrito del visitante en el panel al lado, con sus productos, precios y unidades. */
@Component({
  selector: '__PREFIX__-cart-drawer',
  imports: [StoreCartDrawer, StoreCartPanel],
  template: `
    <__PREFIX__-store-cart-drawer [colors]="style()" [visible]="cart.open()" (visibleChange)="cart.open.set($event)">
      <__PREFIX__-store-cart-panel
        [items]="lines.items()"
        [total]="lines.total()"
        [empty]="!cart.lines().length"
        [loading]="lines.loading()"
        [failed]="lines.failed()"
        (closed)="cart.open.set(false)"
        (quantityChange)="cart.setQuantity($event.id, $event.quantity)"
        (removed)="cart.remove($event)"
        (retry)="lines.refresh()"
        (checkout)="checkout()"
      />
    </__PREFIX__-store-cart-drawer>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class CartDrawer {
  protected readonly cart = inject(CartService);
  protected readonly lines = inject(CartLinesService);
  private readonly store = inject(StorefrontService);
  private readonly router = inject(Router);
  protected readonly style = computed(() => storeVariables(this.store.look()));

  constructor() {
    // Precios y unidades se releen al abrir; lo que se agregue con el panel abierto lo pide `CartLinesService`.
    effect(() => {
      if (this.cart.open()) untracked(() => void this.lines.refresh());
    });
  }

  protected checkout(): void {
    this.cart.open.set(false);
    void this.router.navigateByUrl('/shopping-cart/checkout');
  }
}
