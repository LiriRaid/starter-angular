import { prepareImage } from '@shared/media-library/prepare-image';
import type { MediaAsset, MediaUploader, MediaUploadTarget } from '@shared/media-library/media-uploader';

/** Qué pasó con cada archivo de una subida por lotes. */
export interface MediaBatchSummary {
  /** Las imágenes que se guardaron. */
  readonly created: readonly MediaAsset[];
  /** Cuántas ya estaban con esos mismos bytes: no se subió nada. */
  readonly existing: number;
  /** Los archivos cuyo nombre ya tiene otra imagen en la carpeta: no se reemplaza nada, eso se decide una por una. */
  readonly conflicts: readonly string[];
  /** Los que no se pudieron preparar o subir, con la razón. */
  readonly failed: readonly { readonly name: string; readonly reason: string }[];
}

export interface MediaBatchOptions {
  /** Cómo se deja cada foto lista para la web; por defecto, la reducción de `prepareImage`. */
  readonly prepare?: (file: Blob) => Promise<Blob>;
  /** Cuántos archivos van terminados, antes de empezar cada uno. */
  readonly onProgress?: (done: number, total: number) => void;
  /** El archivo en curso ya está preparado y va a subirse. */
  readonly onPrepared?: () => void;
  /** Con la señal cancelada no se empieza ningún archivo más. */
  readonly signal?: AbortSignal;
}

/**
 * Sube varios archivos de uno en uno a la misma carpeta. Un archivo que falla no detiene a los demás. Nunca reemplaza: una
 * imagen con el mismo nombre y otros bytes se anota en `conflicts`, y la misma imagen no se vuelve a guardar.
 */
export async function uploadImages(
  files: readonly File[],
  target: MediaUploadTarget,
  uploader: MediaUploader,
  options: MediaBatchOptions = {},
): Promise<MediaBatchSummary> {
  const prepare = options.prepare ?? prepareImage;
  const created: MediaAsset[] = [];
  const conflicts: string[] = [];
  const failed: { name: string; reason: string }[] = [];
  let existing = 0;

  for (const [index, file] of files.entries()) {
    if (options.signal?.aborted) break;
    options.onProgress?.(index, files.length);
    let photo: File;
    try {
      const prepared = await prepare(file);
      photo = new File([prepared], file.name, { type: prepared.type });
      options.onPrepared?.();
    } catch (error) {
      failed.push({ name: file.name, reason: error instanceof Error && error.message ? error.message : 'No se pudo preparar la imagen.' });
      continue;
    }
    try {
      const result = await uploader.upload(photo, target);
      if (result.status === 'exists') existing++;
      else if (result.status === 'name_conflict') conflicts.push(file.name);
      else created.push(result.asset);
    } catch {
      failed.push({ name: file.name, reason: 'No se pudo subir la imagen.' });
    }
  }
  return { created, existing, conflicts, failed };
}
