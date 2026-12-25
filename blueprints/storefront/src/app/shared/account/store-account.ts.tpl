import { computed, inject, type Provider } from '@angular/core';
import { Router } from '@angular/router';

import { AccountService, rememberReturn } from '@shared/account/account.service';
import { CartService } from '@shared/cart/cart.service';
import { OrdersService } from '@shared/orders/orders.service';
import { STORE_ACCOUNT, type StoreAccountPort } from '@shared/store-sections/account/account-port';
import { CartLinesService } from '../cart/cart-lines.service';

/** Los datos de verdad de las pantallas de la cuenta y del pedido. Lo pide cada página, para no cargarlo al arrancar. */
export function provideStoreAccount(): Provider {
  return {
    provide: STORE_ACCOUNT,
    useFactory: (): StoreAccountPort => {
      const account = inject(AccountService);
      const orders = inject(OrdersService);
      const cart = inject(CartService);
      const lines = inject(CartLinesService);
      const router = inject(Router);
      return {
        customer: account.customer,
        signOut: () => account.signOut(),
        addresses: () => orders.addresses(),
        saveAddress: (details, id) => orders.saveAddress(details, id),
        setDefaultAddress: (id) => orders.setDefaultAddress(id),
        deleteAddress: (id) => orders.deleteAddress(id),
        photoUrl: () => account.photoUrl(),
        uploadPhoto: (file) => account.uploadPhoto(file),
        removePhoto: () => account.removePhoto(),
        mine: () => orders.mine(),
        watch: (listener) => orders.watch(listener),
        receiptUrl: (path) => orders.receiptUrl(path),
        uploadReceipt: (orderId, file) => orders.uploadReceipt(orderId, file),
        cancel: (orderId) => orders.cancel(orderId),
        cart: {
          count: computed(() => cart.lines().length),
          items: lines.items,
          total: lines.total,
          ready: lines.ready,
          refresh: () => lines.refresh(),
          open: () => cart.open.set(true),
        },
        place: async (details) => {
          const order = await orders.place(details, cart.lines());
          cart.clear();
          return order;
        },
        go: (path, query) => void (query ? router.navigate([path], { queryParams: query }) : router.navigateByUrl(path)),
        rememberReturn,
      };
    },
  };
}
