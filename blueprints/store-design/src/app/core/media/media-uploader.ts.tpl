import { InjectionToken } from '@angular/core';

/**
 * Dónde se guardan las fotos que se suben desde el backoffice (Supabase Storage, R2, tu API). El diseño de la tienda solo
 * guarda la dirección que responde `upload`, así que tiene que ser pública y duradera: `https://…` o una ruta propia.
 *
 * Mientras no se conecta ninguno, la foto se queda en el navegador (`temporaryUploader`) y los campos de imagen lo avisan.
 * Se conecta en los providers de la aplicación:
 *
 * ```ts
 * { provide: MEDIA_UPLOADER, useFactory: () => new SupabaseMediaUploader(inject(SUPABASE)) }
 * ```
 */
export interface MediaUploader {
  /** Guarda la foto, ya reducida, y responde su dirección pública. Si falla o tarda demasiado, rechaza: el modal espera. */
  upload(photo: Blob): Promise<string>;
}

/**
 * Sin almacenamiento: la foto se ve al instante con una dirección `blob:` que solo sirve en esta página y se pierde al
 * recargar. El documento de la tienda nunca la guarda (`withoutTemporaryImages`).
 */
export const temporaryUploader: MediaUploader = { upload: async (photo) => URL.createObjectURL(photo) };

export const MEDIA_UPLOADER = new InjectionToken<MediaUploader>('MEDIA_UPLOADER', { providedIn: 'root', factory: () => temporaryUploader });
