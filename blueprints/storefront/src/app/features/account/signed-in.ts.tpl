import { afterNextRender, effect, inject, signal, untracked } from '@angular/core';
import { Router } from '@angular/router';

import { AccountService, rememberReturn } from '@shared/account/account.service';
import { OrdersService, type AccountHint } from '@shared/orders/orders.service';

/**
 * Lo común de las páginas de quien entró: lee la sesión, manda a entrar a quien no la tiene y pide al API cuánto hay, para
 * dibujar el skeleton con lo que de verdad existe. Se llama al construir el componente.
 */
export function signedInPage(path: string): { readonly account: AccountService; readonly hint: () => AccountHint | null } {
  const account = inject(AccountService);
  const orders = inject(OrdersService);
  const router = inject(Router);
  const hint = signal<AccountHint | null>(null);
  afterNextRender(() => void account.start());
  effect(() => {
    const customer = account.customer();
    if (customer === undefined) return;
    untracked(() => {
      if (customer) {
        void orders.hint().then((value) => hint.set(value), () => undefined);
        return;
      }
      rememberReturn(path);
      void router.navigateByUrl('/sign-in', { replaceUrl: true });
    });
  });
  return { account, hint };
}
