/** El lado más largo de una foto ya preparada, en px. */
export const MAX_IMAGE_SIDE = 1800;
const MEGABYTE = 1024 * 1024;
const MAX_INPUT_BYTES = 40 * MEGABYTE;
const MAX_OUTPUT_BYTES = 5 * MEGABYTE;
const QUALITY = 0.8;
const NOT_PREPARED = 'No se pudo preparar la imagen. Prueba con otra.';

/** Los formatos que se pueden elegir; HEIC no, porque la mayoría de los navegadores no lo abre. */
export const IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/avif'];

/** Por qué no se pudo preparar una foto, dicho para quien la eligió. */
export class ImagePreparationError extends Error {}

/** El tamaño que cabe en `max` sin deformarse; una imagen más pequeña se queda como está. */
export function fitWithin(
  width: number,
  height: number,
  max: number,
): { width: number; height: number } {
  const scale = Math.min(1, max / Math.max(width, height));
  return {
    width: Math.max(1, Math.round(width * scale)),
    height: Math.max(1, Math.round(height * scale)),
  };
}

const encode = (canvas: HTMLCanvasElement, type: string): Promise<Blob | null> =>
  new Promise((resolve) => canvas.toBlob(resolve, type, QUALITY));

/**
 * Deja una foto lista para la web: como mucho `MAX_IMAGE_SIDE` px de lado y en WebP. Un navegador que no escribe WebP
 * responde PNG: se conserva, porque puede haber transparencia, salvo que la foto sea JPEG o el PNG pese demasiado; entonces
 * se pasa a JPEG.
 */
export async function prepareImage(file: Blob): Promise<Blob> {
  if (!IMAGE_TYPES.includes(file.type))
    throw new ImagePreparationError('Elige una imagen JPG, PNG, WebP o AVIF.');
  if (file.size > MAX_INPUT_BYTES) throw new ImagePreparationError('La imagen pesa más de 40 MB.');

  const bitmap = await createImageBitmap(file).catch(() => {
    throw new ImagePreparationError('No se pudo leer la imagen. Prueba con otra.');
  });
  const canvas = document.createElement('canvas');
  try {
    Object.assign(canvas, fitWithin(bitmap.width, bitmap.height, MAX_IMAGE_SIDE));
    const context = canvas.getContext('2d');
    if (!context) throw new ImagePreparationError(NOT_PREPARED);
    context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  } finally {
    bitmap.close();
  }

  let photo = await encode(canvas, 'image/webp');
  if (
    photo &&
    photo.type !== 'image/webp' &&
    (file.type === 'image/jpeg' || photo.size > MAX_OUTPUT_BYTES)
  )
    photo = await encode(canvas, 'image/jpeg');
  if (!photo) throw new ImagePreparationError(NOT_PREPARED);
  if (photo.size > MAX_OUTPUT_BYTES)
    throw new ImagePreparationError(
      'La imagen sigue pesando más de 5 MB después de reducirla. Prueba con otra.',
    );
  return photo;
}
