import { InjectionToken } from '@angular/core';

/** Una imagen de la biblioteca: lo que el almacenamiento guarda de ella y la dirección pública que usa la tienda. */
export interface MediaAsset {
  readonly id: string;
  readonly bucket: 'site-images' | 'product-images';
  readonly folder: string;
  readonly path: string;
  readonly name: string;
  readonly mimeType: string;
  readonly bytes: number;
  readonly createdAt: string;
  readonly url: string;
  /** Algo lo usa (lo publicado o el borrador guardado), así que no se puede borrar. Solo la lista de la biblioteca lo dice; si falta, no se sabe. */
  readonly inUse?: boolean;
}

/**
 * Qué pasó al subir: `created` y `replaced` la guardaron; `exists` es que esos mismos bytes ya estaban (no se subió nada) y
 * `name_conflict` que otra imagen tiene ese nombre en la carpeta (tampoco se subió nada: hay que decidir si reemplazarla).
 */
export type MediaUploadStatus = 'created' | 'replaced' | 'exists' | 'name_conflict';

export interface MediaUploadResult {
  readonly status: MediaUploadStatus;
  /** La imagen guardada; en `exists` y `name_conflict`, la que ya estaba. */
  readonly asset: MediaAsset;
}

/** Dónde va la foto: la carpeta de `site-images`, o la biblioteca de productos con `bucket: 'product-images'`. */
export interface MediaUploadTarget {
  readonly folder: string;
  readonly bucket?: MediaAsset['bucket'];
}

/**
 * Dónde se guardan las fotos que se suben desde el backoffice. El diseño de la tienda solo guarda la dirección pública del
 * resultado, así que tiene que ser duradera. Se conecta en los providers de la aplicación (`HttpMediaUploader`: el Worker de
 * administración, que nombra el archivo por el hash de sus bytes y no deja duplicar).
 *
 * Mientras no se conecta ninguno, la foto se queda en el navegador (`temporaryUploader`) y los campos de imagen lo avisan.
 */
export interface MediaUploader {
  /** Guarda la foto, ya reducida. Con `replace`, una imagen del mismo nombre cede su lugar. Si falla o tarda, rechaza. */
  upload(photo: Blob, target: MediaUploadTarget, options?: { readonly replace?: boolean }): Promise<MediaUploadResult>;
}

/**
 * Sin almacenamiento: la foto se ve al instante con una dirección `blob:` que solo sirve en esta página y se pierde al
 * recargar. El documento de la tienda nunca la guarda (`withoutTemporaryImages`).
 */
const temporaryUploader: MediaUploader = {
  upload: async (photo, target) => ({
    status: 'created',
    asset: {
      id: 'temporary',
      bucket: target.bucket ?? 'site-images',
      folder: target.folder,
      path: '',
      name: '',
      mimeType: photo.type,
      bytes: photo.size,
      createdAt: new Date().toISOString(),
      url: URL.createObjectURL(photo),
    },
  }),
};

export const MEDIA_UPLOADER = new InjectionToken<MediaUploader>('MEDIA_UPLOADER', {
  providedIn: 'root',
  factory: () => temporaryUploader,
});
