import { CART_STORAGE_KEY } from '@shared/cart/cart.service';
import { LIKES_STORAGE_KEY, VISITOR_STORAGE_KEY } from '@shared/catalog/catalog.service';

/** Lo que es del cliente y no se borra: perder el carrito al «limpiar» sería culpa de la tienda. Los «me gusta» van con su identificador de visitante. */
const KEEP: readonly string[] = [CART_STORAGE_KEY, LIKES_STORAGE_KEY, VISITOR_STORAGE_KEY];

/** Borra lo que la tienda guarda en el navegador, menos el carrito y los «me gusta». Las cuentas de Google no se tocan. */
export async function clearSiteData(): Promise<void> {
  const keys = Array.from({ length: localStorage.length }, (_, index) => localStorage.key(index)!);
  for (const key of keys) if (!KEEP.includes(key)) localStorage.removeItem(key);
  sessionStorage.clear();
  if ('caches' in globalThis) await Promise.all((await caches.keys()).map((key) => caches.delete(key)));
}
