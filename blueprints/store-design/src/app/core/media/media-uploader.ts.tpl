import { InjectionToken } from '@angular/core';

/**
 * Dónde se guardan las fotos que se suben desde el backoffice (Supabase Storage, R2, tu API). El diseño de la tienda solo
 * guarda la dirección que responde `upload`, así que tiene que ser pública y duradera: `https://…` o una ruta propia.
 *
 * Mientras no se conecta ninguno no se sube nada, y los campos de imagen lo avisan y aceptan una dirección. Se conecta en
 * los providers de la aplicación:
 *
 * ```ts
 * { provide: MEDIA_UPLOADER, useFactory: () => new SupabaseMediaUploader(inject(SUPABASE)) }
 * ```
 */
export interface MediaUploader {
  /** Guarda la foto, ya reducida, y responde su dirección pública. Si falla o tarda demasiado, rechaza: el modal espera. */
  upload(photo: Blob): Promise<string>;
}

export const MEDIA_UPLOADER = new InjectionToken<MediaUploader | null>('MEDIA_UPLOADER', { providedIn: 'root', factory: () => null });
