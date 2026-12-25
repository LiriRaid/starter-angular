import { ChangeDetectionStrategy, Component, afterNextRender, inject } from '@angular/core';

import { AccountService } from '@shared/account/account.service';
import { StoreCheckoutView } from '@shared/store-sections/account/store-checkout-view';
import { provideStoreAccount } from '@shared/account/store-account';
import { StoreShell } from '@shared/store-shell/store-shell';

/** Confirmar el pedido. */
@Component({
  selector: '__PREFIX__-checkout',
  imports: [StoreShell, StoreCheckoutView],
  providers: [provideStoreAccount()],
  template: `
    <__PREFIX__-store-shell [wide]="true" [fit]="true">
      <__PREFIX__-store-checkout-view />
    </__PREFIX__-store-shell>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Checkout {
  constructor() {
    const account = inject(AccountService);
    afterNextRender(() => void account.start());
  }
}
