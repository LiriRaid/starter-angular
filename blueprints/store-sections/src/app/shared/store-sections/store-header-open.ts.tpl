import { InjectionToken } from '@angular/core';

/** Los botones del header que abren algo de la tienda. */
export type StoreHeaderTarget = 'account' | 'cart';

/** Qué hace la tienda cuando se pulsan. Por defecto nada, que es lo que hace la vista previa del backoffice. */
export const STORE_HEADER_OPEN = new InjectionToken<(target: StoreHeaderTarget) => void>('STORE_HEADER_OPEN', {
  providedIn: 'root',
  factory: () => () => undefined,
});
