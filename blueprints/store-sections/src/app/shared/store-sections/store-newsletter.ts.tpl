import { InjectionToken } from '@angular/core';

/**
 * Guarda el correo de quien se suscribe al boletín; si no se pudo, la promesa se rechaza. Por defecto no guarda nada,
 * que es lo que hace la vista previa del backoffice; la tienda lo reemplaza con la escritura en su base.
 */
export const STORE_NEWSLETTER = new InjectionToken<(email: string) => Promise<void>>('STORE_NEWSLETTER', {
  providedIn: 'root',
  factory: () => () => Promise.resolve(),
});
