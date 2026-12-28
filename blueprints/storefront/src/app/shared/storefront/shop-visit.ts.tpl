import { NavigationEnd, NavigationStart, type Router } from '@angular/router';

import type { StoreShopMemory } from '@shared/store-sections/store-shop-memory';

const path = (url: string): string => url.split(/[?#]/)[0]!;
const garment = (url: string): boolean => url.startsWith('/product/');

/** La Tienda se acuerda de dónde se iba solo mientras se va a un producto y se vuelve: cualquier otro destino la olvida. */
export function forgetShopElsewhere(router: Router, memory: StoreShopMemory): void {
  /** La última página que no era un producto: a la que se puede volver. */
  let origin = '';
  router.events.subscribe((event) => {
    if (event instanceof NavigationStart && !garment(router.url)) origin = path(router.url);
    else if (event instanceof NavigationEnd) {
      const next = path(event.urlAfterRedirects);
      if (!garment(next) && next !== origin) memory.forget();
    }
  });
}
