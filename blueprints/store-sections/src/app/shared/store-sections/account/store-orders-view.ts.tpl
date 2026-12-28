import { ChangeDetectionStrategy, Component, inject, input } from '@angular/core';

import { SaButton } from '../../components/sa-button/sa-button';
import { STORE_ACCOUNT } from './account-port';
import { MyOrders } from './store-orders';

/** La pantalla de los pedidos: volver a la cuenta y la lista. */
@Component({
  selector: '__PREFIX__-store-orders-view',
  imports: [MyOrders, SaButton],
  template: `
    <div class="orders-view">
      <sa-button class="orders-back" icon="ArrowLeft" label="Volver a tu cuenta" styleClass="store-filled" (onClick)="account.go('/profile')" />
      @if (account.customer()) {
        <__PREFIX__-my-orders [placed]="placed()" [expected]="expected()" />
      } @else {
        <h2 class="store-heading">Mis pedidos</h2>
        <p role="status" class="orders-view-hidden">Cargando tus pedidos…</p>
      }
    </div>
  `,
  styleUrls: ['./store-buttons.css'],
  styles: `
    .orders-view {
      display: flex;
      flex-direction: column;
      gap: 1rem;
      width: min(80rem, 100% - 2rem);
      margin-inline: auto;
    }

    .orders-back {
      align-self: flex-start;
    }

    .orders-view-hidden {
      position: absolute;
      width: 1px;
      height: 1px;
      overflow: hidden;
      clip-path: inset(50%);
      white-space: nowrap;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreOrdersView {
  protected readonly account = inject(STORE_ACCOUNT);
  readonly placed = input<string | null>(null);
  readonly expected = input<number | null>(null);
}
