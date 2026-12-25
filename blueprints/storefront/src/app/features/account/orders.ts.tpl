import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { ActivatedRoute } from '@angular/router';

import { StoreOrdersView } from '@shared/store-sections/account/store-orders-view';
import { StoreShell } from '@shared/store-shell/store-shell';
import { signedInPage } from './signed-in';
import { provideStoreAccount } from '@shared/account/store-account';

/** Los pedidos de quien entró. */
@Component({
  selector: '__PREFIX__-orders-page',
  imports: [StoreShell, StoreOrdersView],
  providers: [provideStoreAccount()],
  template: `
    <__PREFIX__-store-shell [wide]="true" [fit]="true">
      <__PREFIX__-store-orders-view [placed]="placed" [expected]="hint()?.orders ?? null" />
    </__PREFIX__-store-shell>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class OrdersPage {
  private readonly query = inject(ActivatedRoute).snapshot.queryParamMap;
  // Los correos ya enviados traen «pedido».
  protected readonly placed = this.query.get('order') ?? this.query.get('pedido');
  private readonly page = signedInPage('/orders');
  protected readonly hint = this.page.hint;
}
