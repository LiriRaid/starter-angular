import { InjectionToken, signal, type Signal } from '@angular/core';

/**
 * Las unidades que lleva el carrito, para el número del header. Por defecto ninguna, que es lo que ve la vista previa del
 * backoffice; la tienda lo reemplaza con su carrito.
 */
export const STORE_CART_COUNT = new InjectionToken<Signal<number>>('STORE_CART_COUNT', {
  providedIn: 'root',
  factory: () => signal(0),
});
