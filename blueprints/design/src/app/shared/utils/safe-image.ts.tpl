/** Lo más largo que se acepta como dirección de una imagen o un enlace. */
const MAX_URL = 2048;
/** Las imágenes de muestra van en línea como SVG; una más larga no es de muestra. */
const MAX_INLINE_IMAGE = 4000;

/** `https://…` o una ruta propia (`/x`, no `//x`): lo único que se pinta o se enlaza tal cual. */
export function isSafePath(value: string): boolean {
  if (value.length > MAX_URL || value.includes('\\')) return false;
  return /^https?:\/\/[^\s]+$/i.test(value) || /^\/(?!\/)[^\s]*$/.test(value);
}

/** Una foto que aún no está en un almacenamiento: su dirección solo sirve en la página que la creó. */
export const isTemporaryImage = (value: unknown): boolean => typeof value === 'string' && /^blob:https?:\/\/[^\s]+$/i.test(value);

/** `https://…` o una ruta propia; las imágenes de muestra son SVG en línea y las temporales, `blob:`. Lo demás, vacío. */
export function safeImage(value: unknown): string | undefined {
  if (typeof value !== 'string') return undefined;
  if (value === '' || isTemporaryImage(value)) return value;
  if (value.startsWith('data:image/svg+xml') && value.length <= MAX_INLINE_IMAGE) return value;
  return isSafePath(value) ? value : '';
}
